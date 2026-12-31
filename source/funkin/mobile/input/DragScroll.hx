package funkin.mobile.input;

import flixel.FlxG;

/**
 * Finger drag scrolling for the editors, which only expect a mouse wheel.
 * A scroll area calls `take()` to use the drag, which also cancels the tap that would follow it.
 */
class DragScroll
{
	static inline var THRESHOLD:Float = 12;

	/** True once a scroll area used the current drag, until the next press. */
	public static var consumed(default, null):Bool = false;

	static var delta:Float = 0;
	static var startY:Float = 0;
	static var lastY:Float = 0;
	static var dragging:Bool = false;
	static var initialized:Bool = false;

	public static function init()
	{
		#if mobile
		if (initialized)
			return;
		initialized = true;
		FlxG.signals.preUpdate.add(update);
		#end
	}

	static function update()
	{
		delta = 0;
		if (FlxG.mouse.justPressed)
		{
			startY = lastY = FlxG.mouse.viewY;
			dragging = consumed = false;
		}
		else if (FlxG.mouse.pressed)
		{
			var y = FlxG.mouse.viewY;
			if (!dragging && Math.abs(y - startY) > THRESHOLD)
				dragging = true;
			if (dragging)
				delta = y - lastY;
			if (dragging || Math.abs(y - startY) <= THRESHOLD)
				lastY = y;
		}
	}

	/** How far the finger moved this frame, or 0 if it isn't dragging. */
	public static function take():Float
	{
		if (!dragging || !FlxG.mouse.pressed)
			return 0;
		consumed = true;
		return delta;
	}
}
