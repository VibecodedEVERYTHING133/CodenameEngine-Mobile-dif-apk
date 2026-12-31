package funkin.mobile.ui;

import flixel.FlxG;
import funkin.backend.MusicBeatState;
import funkin.backend.assets.ModsFolder;
import funkin.editors.EditorPicker;
import funkin.game.PlayState;
import funkin.editors.ui.UIState;
import funkin.menus.MainMenuState;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.MouseEvent;
import openfl.events.TouchEvent;
import openfl.text.TextField;
import openfl.text.TextFormat;
import openfl.text.TextFormatAlign;

/**
 * A small MENU tab that is always reachable, so a broken or custom screen can't trap the player.
 * It is drawn above the game with OpenFL, so mod scripts, cameras and substates don't affect it.
 */
class EscapeMenu extends Sprite
{
	static var instance:EscapeMenu = null;

	var tab:Sprite;
	var panel:Sprite;
	var openEditors:Bool = false;
	var testText:TextField = null;
	var lastKey:String = "none";
	var lastButton:String = "none";

	public static function init()
	{
		#if mobile
		if (instance != null)
			return;
		openfl.Lib.current.stage.addChild(instance = new EscapeMenu());
		#end
	}

	public function new()
	{
		super();
		// Keep these taps from also reaching the game underneath
		for (type in [MouseEvent.MOUSE_DOWN, MouseEvent.MOUSE_UP, MouseEvent.CLICK])
			addEventListener(type, (e:Event) -> e.stopPropagation());
		for (type in [TouchEvent.TOUCH_BEGIN, TouchEvent.TOUCH_END, TouchEvent.TOUCH_MOVE])
			addEventListener(type, (e:Event) -> e.stopPropagation());

		openfl.Lib.current.stage.addEventListener(openfl.events.KeyboardEvent.KEY_DOWN, (e:openfl.events.KeyboardEvent) -> lastKey = "code " + e.keyCode);
		FlxG.signals.postUpdate.add(updateTest);
		FlxG.signals.postUpdate.add(refresh);
		FlxG.signals.postStateSwitch.add(onStateSwitched);
	}

	function refresh()
	{
		// Out of the way while notes are being played
		// (a song that froze or never started still gets the button)
		var playing = (FlxG.state is PlayState) && FlxG.state.subState == null && FlxG.sound.music != null && FlxG.sound.music.playing;
		// Leaving during the first-launch setup would skip copying the game files
		var setup = (FlxG.state is funkin.mobile.system.CopyState) #if android || (FlxG.state is funkin.mobile.system.StoragePermissionState) #end;
		if ((playing || setup) && panel != null)
			close();

		var height = stage != null ? stage.stageHeight : 720;
		var unit = height / 12;
		if (tab == null || Math.abs(tab.height - unit) > 2)
		{
			if (tab != null)
				removeChild(tab);
			tab = makeButton("MENU", unit * 1.2, unit, open);
			tab.alpha = 0.4;
			addChild(tab);
		}
		tab.y = height * 0.3;
		tab.visible = !playing && !setup && panel == null;
		if (parent != null && parent.getChildIndex(this) != parent.numChildren - 1)
			parent.addChild(this);
	}

	function makeButton(name:String, width:Float, height:Float, action:Void->Void):Sprite
	{
		var button = new Sprite();
		button.graphics.beginFill(0x202028, 0.95);
		button.graphics.drawRect(0, 0, width, height);
		button.graphics.endFill();

		var label = new TextField();
		var format = new TextFormat("_sans", Std.int(height * 0.38), 0xFFFFFF);
		format.align = TextFormatAlign.CENTER;
		label.defaultTextFormat = format;
		label.text = name;
		label.width = width;
		label.height = height * 0.6;
		label.y = height * 0.22;
		label.selectable = false;
		label.mouseEnabled = false;
		button.addChild(label);
		button.addEventListener(MouseEvent.CLICK, (_) -> action());
		return button;
	}

	function open()
	{
		close();
		var width = stage.stageWidth;
		var height = stage.stageHeight;
		panel = new Sprite();
		panel.graphics.beginFill(0x000000, 0.8);
		panel.graphics.drawRect(0, 0, width, height);
		panel.graphics.endFill();

		var options:Array<{name:String, action:Void->Void}> = [{name: "Back to game", action: close}];
		if (FlxG.state.subState != null)
			options.push({name: "Close popup / Resume", action: closePopup});
		if (Options.devMode && !Flags.DISABLE_EDITORS && !(FlxG.state is UIState))
			options.push({name: "Editors", action: editors});
		options.push({name: "Exit to main menu", action: mainMenu});
		options.push({name: "Controller test", action: controllerTest});
		if (Options.devFiles)
			options.push({name: "Turn off developer files", action: () -> {
				Options.devFiles = false;
				Options.save();
				unlock();
				FlxG.switchState(new funkin.backend.system.MainState());
			}});
		if (ModsFolder.currentModFolder != null)
			options.push({name: "Turn off mod", action: () -> {
				unlock();
				ModsFolder.switchMod(null);
			}});
		options.push({name: "Quit game", action: () -> Sys.exit(0)});

		var itemHeight = height / (options.length + 2);
		var itemWidth = width * 0.5;
		for (index => option in options)
		{
			var button = makeButton(option.name, itemWidth, itemHeight * 0.85, () -> {
				close();
				option.action();
			});
			button.x = (width - itemWidth) / 2;
			button.y = itemHeight * (index + 1);
			panel.addChild(button);
		}
		addChild(panel);
		tab.visible = false;
	}

	function close()
	{
		if (panel == null)
			return;
		removeChild(panel);
		panel = null;
		testText = null;
	}

	/** Shows what a controller sends, to find out which buttons reach the game. */
	function controllerTest()
	{
		var width = stage.stageWidth;
		var height = stage.stageHeight;
		panel = new Sprite();
		panel.graphics.beginFill(0x000000, 0.9);
		panel.graphics.drawRect(0, 0, width, height);
		panel.graphics.endFill();
		testText = new TextField();
		testText.defaultTextFormat = new TextFormat("_sans", Std.int(height / 22), 0xFFFFFF);
		testText.x = width * 0.08;
		testText.y = height * 0.08;
		testText.width = width * 0.84;
		testText.height = height * 0.65;
		testText.wordWrap = true;
		testText.selectable = false;
		panel.addChild(testText);
		var done = makeButton("Close", width * 0.3, height * 0.12, close);
		done.x = width * 0.35;
		done.y = height * 0.8;
		panel.addChild(done);
		addChild(panel);
		tab.visible = false;
	}

	function updateTest()
	{
		if (testText == null)
			return;
		var pads = FlxG.gamepads.getActiveGamepads();
		var sticks = "";
		for (pad in pads)
		{
			var pressed = pad.firstJustPressedID();
			if (pressed != NONE)
				lastButton = pressed.toString();
			sticks += "\n" + pad.name + "  left stick: " + Math.round(pad.analog.value.LEFT_STICK_X * 100) / 100 + ", " + Math.round(pad.analog.value.LEFT_STICK_Y * 100) / 100;
		}
		testText.text = "Press buttons and move the sticks, then take a screenshot.\n\nGamepads found: " + pads.length + sticks
			+ "\nLast gamepad button: " + lastButton + "\nLast key: " + lastKey;
	}

	/** Stops the current screen's scripts and transitions from blocking the way out. */
	function unlock()
	{
		if (FlxG.state is MusicBeatState)
			(cast FlxG.state : MusicBeatState).stateScripts = null;
		MusicBeatState.skipTransOut = true;
	}

	function closePopup()
	{
		var state = FlxG.state;
		state.persistentUpdate = true;
		// Scripts are set aside just for this call, so they can't refuse to close
		if (state is MusicBeatState)
		{
			var music:MusicBeatState = cast state;
			var scripts = music.stateScripts;
			music.stateScripts = null;
			state.closeSubState();
			music.stateScripts = scripts;
		}
		else
			state.closeSubState();
	}

	function mainMenu()
	{
		unlock();
		if (FlxG.sound.music != null)
			FlxG.sound.music.stop();
		funkin.backend.utils.CoolUtil.playMenuSong();
		// false: the built-in main menu, without a mod's script
		FlxG.switchState(new MainMenuState(false));
	}

	function editors()
	{
		openEditors = true;
		mainMenu();
	}

	function onStateSwitched()
	{
		close();
		if (!openEditors)
			return;
		openEditors = false;
		FlxG.state.persistentUpdate = false;
		FlxG.state.persistentDraw = true;
		FlxG.state.openSubState(new EditorPicker());
	}
}
