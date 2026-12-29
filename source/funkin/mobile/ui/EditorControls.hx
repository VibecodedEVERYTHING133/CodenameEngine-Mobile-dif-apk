package funkin.mobile.ui;

import flixel.FlxCamera;
import flixel.FlxG;
import flixel.input.keyboard.FlxKey;
import flixel.math.FlxPoint;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import funkin.editors.alphabet.AlphabetEditor;
import funkin.editors.character.CharacterEditor;
import funkin.editors.charter.Charter;
import funkin.editors.stage.StageEditor;
import funkin.mobile.input.ExternalInput;
import funkin.mobile.input.PCInput;
import funkin.mobile.input.TouchUtil;

/**
 * On-screen keyboard and mouse controls for the editors.
 * Buttons press the same keys a physical keyboard would, so the editors' own shortcuts handle them.
 */
class EditorControls
{
	static inline var BUTTON_WIDTH:Int = 104;
	static inline var BUTTON_HEIGHT:Int = 64;
	static inline var GAP:Int = 8;
	static inline var MARGIN:Int = 12;
	static inline var WHEEL_REPEAT:Float = 0.12;

	static var initialized:Bool = false;
	static var owner:flixel.FlxState = null;
	static var camera:FlxCamera = null;
	static var toggle:EditorButton = null;
	static var rightClick:EditorButton = null;
	static var buttons:Array<EditorButton> = [];
	static var expanded:Bool = false;
	static var held:Array<FlxKey> = [];
	static var swallowing:Bool = false;
	static var rightDown:Bool = false;
	static var wheelTimer:Float = 0;

	public static function init()
	{
		if (initialized)
			return;
		initialized = true;
		FlxG.signals.preUpdate.add(onPreUpdate);
		FlxG.signals.preStateSwitch.add(onStateSwitch);
		FlxG.signals.focusLost.add(releaseAll);
	}

	static function onStateSwitch()
	{
		releaseAll();
		owner = null;
		camera = null;
		toggle = rightClick = null;
		buttons = [];
		expanded = false;
	}

	static function releaseAll()
	{
		for (key in held)
			PCInput.setKey(key, false);
		held = [];
		setRight(false);
		swallowing = false;
	}

	static function isEditor(state:flixel.FlxState):Bool
		return (state is Charter) || (state is CharacterEditor) || (state is StageEditor) || (state is AlphabetEditor);

	static function onPreUpdate()
	{
		var state = FlxG.state;
		// Hidden while a popup or menu is open, those are used by tapping them directly
		if (!isEditor(state) || state.subState != null || ExternalInput.touchDisabled)
		{
			releaseAll();
			setVisible(false);
			return;
		}

		if (owner != state)
			build(state);
		if (camera == null)
			return;

		// Cameras added later by the editor would otherwise draw over the buttons
		if (FlxG.cameras.list[FlxG.cameras.list.length - 1] != camera)
		{
			FlxG.cameras.remove(camera, false);
			FlxG.cameras.add(camera, false);
		}

		setVisible(true);
		layout();
		update();
	}

	static function build(state:flixel.FlxState)
	{
		releaseAll();
		owner = state;
		buttons = [];
		expanded = false;

		camera = new FlxCamera();
		camera.bgColor = 0;
		FlxG.cameras.add(camera, false);

		toggle = add("KEYS", [], TOGGLE);
		add("ESC", [ESCAPE]);
		add("CTRL", [CONTROL], STICKY);
		add("SHIFT", [SHIFT], STICKY);
		add("ALT", [ALT], STICKY);
		rightClick = add("R-CLICK", [], STICKY);
		add("SCRL UP", [], WHEEL(1));
		add("SCRL DN", [], WHEEL(-1));
		add("SAVE", [CONTROL, S]);

		if (state is Charter)
		{
			addHistory([CONTROL, Y]);
			add("PLAY", [SPACE]);
			add("COPY", [CONTROL, C]);
			add("PASTE", [CONTROL, V]);
			add("CUT", [CONTROL, X]);
			add("DELETE", [DELETE]);
			add("SEL ALL", [CONTROL, A]);
			add("STEP <", [W]);
			add("STEP >", [S]);
			add("SECT <", [A]);
			add("SECT >", [D]);
			add("SNAP -", [X]);
			add("SNAP +", [Z]);
			add("SUS -", [Q]);
			add("SUS +", [E]);
			addZoom();
		}
		else if (state is CharacterEditor)
		{
			addHistory([CONTROL, Y]);
			add("PLAY", [SPACE]);
			add("ANIM UP", [W]);
			add("ANIM DN", [S]);
			addArrows();
			add("COPY", [CONTROL, C]);
			add("PASTE", [CONTROL, V]);
			add("CLEAR", [CONTROL, R]);
			addZoom();
		}
		else if (state is StageEditor)
		{
			addHistory([CONTROL, SHIFT, Z]);
			add("SEL ALL", [CONTROL, A]);
			add("DESEL", [CONTROL, D]);
			add("INVERT", [CONTROL, SHIFT, I]);
			addZoom();
		}
		else
		{
			addArrows();
			add("PART UP", [K]);
			add("PART DN", [I]);
			add("PART L", [L]);
			add("PART R", [J]);
			addZoom();
		}
	}

	static function addHistory(redo:Array<FlxKey>)
	{
		add("UNDO", [CONTROL, Z]);
		add("REDO", redo);
	}

	static function addArrows()
	{
		add("LEFT", [LEFT]);
		add("DOWN", [DOWN]);
		add("UP", [UP]);
		add("RIGHT", [RIGHT]);
	}

	static function addZoom()
	{
		add("ZOOM +", [CONTROL, NUMPADPLUS]);
		add("ZOOM -", [CONTROL, NUMPADMINUS]);
		add("ZOOM 0", [CONTROL, NUMPADZERO]);
	}

	static function add(name:String, keys:Array<FlxKey>, ?kind:EditorButtonKind):EditorButton
	{
		var button = new EditorButton(name, keys, kind != null ? kind : KEYS, BUTTON_WIDTH, BUTTON_HEIGHT);
		button.cameras = [camera];
		button.label.cameras = [camera];
		owner.add(button);
		buttons.push(button);
		return button;
	}

	static function setVisible(visible:Bool)
	{
		for (button in buttons)
		{
			var shown = visible && (expanded || button == toggle);
			button.enabled = button.visible = shown;
		}
	}

	static function layout()
	{
		var columns = Std.int(Math.max(1, Math.floor((FlxG.width - MARGIN * 2) * 0.75 / (BUTTON_WIDTH + GAP))));
		var index = 0;
		for (button in buttons)
		{
			// The toggle sits in the bottom right corner, the rest fill rows to its left
			if (button == toggle)
			{
				button.x = FlxG.width - BUTTON_WIDTH - MARGIN;
				button.y = FlxG.height - BUTTON_HEIGHT - MARGIN;
				continue;
			}
			var column = index % columns;
			var row = Std.int(index / columns);
			button.x = FlxG.width - MARGIN - (column + 2) * (BUTTON_WIDTH + GAP) + GAP;
			button.y = FlxG.height - MARGIN - (row + 1) * (BUTTON_HEIGHT + GAP) + GAP;
			index++;
		}
	}

	static function update()
	{
		var desired:Array<FlxKey> = [];
		var onButton = false;
		var freshPress = false;
		var anyDown = false;
		var wheel = 0;

		#if FLX_TOUCH
		var point = FlxPoint.get();
		for (touch in FlxG.touches.list)
		{
			if (touch.pressed)
				anyDown = true;
			var hit:EditorButton = null;
			for (button in buttons)
				if (button.visible && button.touchHits(touch.getWorldPosition(camera, point), camera))
				{
					hit = button;
					break;
				}

			if (touch.justPressed || TouchUtil.isQuickTap(touch))
			{
				if (hit == null)
					freshPress = true;
				else
				{
					hit.touchID = touch.touchPointID;
					onButton = true;
					funkin.mobile.system.Haptics.light();
					switch (hit.kind)
					{
						case TOGGLE:
							expanded = !expanded;
							setVisible(true);
						case STICKY:
							hit.latched = !hit.latched;
						case WHEEL(direction):
							wheel = direction;
							wheelTimer = WHEEL_REPEAT * 3;
						case KEYS:
					}
				}
			}
		}

		for (button in buttons)
		{
			button.held = false;
			if (button.touchID == null)
				continue;
			for (touch in FlxG.touches.list)
				if (touch.touchPointID == button.touchID && (touch.pressed || TouchUtil.isQuickTap(touch) || touch.justPressed))
					button.held = true;
			if (!button.held)
				button.touchID = null;
		}
		point.put();
		#end

		for (button in buttons)
		{
			switch (button.kind)
			{
				case STICKY:
					if (button.latched)
						for (key in button.keys)
							if (!desired.contains(key))
								desired.push(key);
				case KEYS:
					if (button.held)
						for (key in button.keys)
							if (!desired.contains(key))
								desired.push(key);
				case WHEEL(direction):
					if (button.held && wheel == 0)
					{
						wheelTimer -= FlxG.elapsed;
						if (wheelTimer <= 0)
						{
							wheel = direction;
							wheelTimer = WHEEL_REPEAT;
						}
					}
				case TOGGLE:
			}
		}

		for (key in held)
			if (!desired.contains(key))
				PCInput.setKey(key, false);
		for (key in desired)
			if (!held.contains(key))
				PCInput.setKey(key, true);
		held = desired;

		#if FLX_MOUSE
		if (wheel != 0)
			@:privateAccess FlxG.mouse.wheel = wheel;

		// Keep taps on the buttons from also clicking the editor behind them
		if (onButton)
			swallowing = true;
		if (swallowing)
		{
			@:privateAccess FlxG.mouse._leftButton.reset();
			if (!anyDown)
				swallowing = false;
		}
		// R-CLICK turns the next tap or drag on the editor into a right click
		else if (rightClick.latched || rightDown)
		{
			@:privateAccess FlxG.mouse._leftButton.reset();
			if (freshPress)
				setRight(true);
			else if (rightDown && !anyDown)
			{
				setRight(false);
				rightClick.latched = false;
			}
		}
		#end
	}

	static function setRight(down:Bool)
	{
		#if FLX_MOUSE_ADVANCED
		if (down == rightDown)
			return;
		rightDown = down;
		@:privateAccess {
			var button = FlxG.mouse._rightButton;
			if (down)
				button.press();
			else
				button.release();
			button.last = button.current;
		}
		#end
	}
}

private enum EditorButtonKind
{
	KEYS;
	STICKY;
	TOGGLE;
	WHEEL(direction:Int);
}

private class EditorButton extends MobileButton
{
	public var keys:Array<FlxKey>;
	public var kind:EditorButtonKind;
	public var label:FlxText;
	public var held:Bool = false;
	public var latched:Bool = false;
	public var touchID:Null<Int> = null;

	public function new(name:String, keys:Array<FlxKey>, kind:EditorButtonKind, width:Int, height:Int)
	{
		super(0, 0, null, null, 1);
		this.keys = keys;
		this.kind = kind;

		makeGraphic(width, height, 0xFF202028);
		updateHitbox();

		label = new FlxText(0, 0, width, name, 22);
		label.setFormat(funkin.backend.assets.Paths.font("vcr.ttf"), 22, FlxColor.WHITE, CENTER);
		label.scrollFactor.set();
	}

	// EditorControls reads the touches itself, this stops MobileButton reacting a second time
	override function update(elapsed:Float) {}

	override function draw()
	{
		if (ExternalInput.touchDisabled)
			return;
		color = latched ? 0xFFB070FF : 0xFFFFFFFF;
		alpha = held || latched ? 0.9 : 0.6;
		super.draw();
		label.setPosition(x, y + (height - label.height) / 2);
		label.draw();
	}

	override function destroy()
	{
		label = flixel.util.FlxDestroyUtil.destroy(label);
		super.destroy();
	}
}
