package funkin.mobile.system;

#if android
import flixel.FlxG;
import flixel.FlxState;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import funkin.backend.utils.StorageUtil;

/**
 * Asks for "All files access" on startup, so the game folder can live outside Android/data.
 */
class StoragePermissionState extends FlxState
{
	var message:FlxText;
	var allow:FlxText;
	var skip:FlxText;
	var granted:Bool = false;
	var checkTimer:Float = 0;

	public static function shouldShow():Bool
		return !AndroidStorage.hasAllFilesAccess();

	override function create()
	{
		super.create();
		FlxG.mouse.visible = false;
		message = makeText(FlxG.height * 0.2, 28,
			'Allow file access to keep your game folder in\nInternal storage/${StorageUtil.EXTERNAL_FOLDER}\ninstead of Android/data.');
		allow = makeText(FlxG.height * 0.6, 40, "[ ALLOW FILE ACCESS ]");
		skip = makeText(FlxG.height * 0.8, 24, "[ Not now, use Android/data ]");
	}

	function makeText(y:Float, size:Int, text:String):FlxText
	{
		var field = new FlxText(0, y, FlxG.width, text, size);
		field.setFormat(null, size, FlxColor.WHITE, CENTER);
		add(field);
		return field;
	}

	static function tappedLine(field:FlxText):Bool
	{
		for (touch in FlxG.touches.list)
			if (touch.justReleased && Math.abs(touch.screenY - (field.y + field.height / 2)) < field.height)
				return true;
		return FlxG.touches.list.length == 0 && FlxG.mouse.justReleased && Math.abs(FlxG.mouse.viewY - (field.y + field.height / 2)) < field.height;
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);

		if (granted)
		{
			// The folder is chosen at startup, so the game has to be opened again
			if (FlxG.touches.justReleased().length > 0 || FlxG.mouse.justReleased)
				Sys.exit(0);
			return;
		}

		checkTimer -= elapsed;
		if (checkTimer <= 0)
		{
			checkTimer = 0.5;
			if (AndroidStorage.hasAllFilesAccess())
			{
				granted = true;
				message.text = "File access allowed.\nTap to close, then open the game again.";
				allow.visible = skip.visible = false;
				return;
			}
		}

		if (tappedLine(allow))
			AndroidStorage.requestAllFilesAccess();
		else if (tappedLine(skip))
			FlxG.switchState(CopyState.needsCopy() ? new CopyState() : new funkin.backend.system.MainState());
	}
}
#end
