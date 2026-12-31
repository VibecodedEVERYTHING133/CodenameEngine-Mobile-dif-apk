package funkin.mobile.system;

import funkin.backend.assets.ModsFolder;
import funkin.backend.utils.StorageUtil;
#if sys
import sys.FileSystem;
import sys.io.File;
#end

/**
 * Debug only: a "devfiles" folder whose scripts and assets replace the game's, for testing without a new build.
 */
class DevFiles
{
	public static inline var FOLDER:String = "devfiles";

	static inline var README:String = "DEBUG ONLY - files here replace the game's files and can crash it.\n"
		+ "Turn it off in Options > Debug, or with MENU > Turn off developer files.\n\n"
		+ "Use the same paths as the game's assets folder, for example:\n"
		+ "  images/menus/menuBG.png        replaces a picture\n"
		+ "  data/states/MainMenuState.hx   script that changes the main menu\n"
		+ "  data/globals/test.hx           script that always runs\n"
		+ "  songs/                         songs\n\n"
		+ "The engine's own source code can't be edited here, only scripts and assets.\n";

	public static function getPath():String
		return StorageUtil.storageDirectory + FOLDER;

	static function createFolders()
	{
		var path = getPath() + "/";
		for (folder in ["data/states", "data/globals", "images", "songs"])
			StorageUtil.createDirectory(path + folder);
		#if sys
		try
		{
			if (!FileSystem.exists(path + "README.txt"))
				File.saveContent(path + "README.txt", README);
		}
		catch (_:Dynamic) {}
		#end
	}

	public static function load()
	{
		#if MOD_SUPPORT
		if (!Options.devFiles || !Options.devMode)
			return;
		createFolders();
		Paths.assetsTree.addLibrary(ModsFolder.loadLibraryFromFolder(FOLDER, getPath(), true, FOLDER));
		#end
	}

	public static function onToggle()
	{
		if (Options.devFiles)
		{
			createFolders();
			lime.app.Application.current.window.alert("For testing only. Files in this folder replace the game's files and can break or crash it:\n\n"
				+ getPath() + "\n\nTo undo it, use MENU > Turn off developer files.", "Developer files: WARNING");
		}
		Options.save();
		ModsFolder.reloadMods();
	}
}
