package funkin.backend.utils;

#if sys
import haxe.io.Bytes;
import haxe.io.Output;
import sys.FileSystem;
import sys.io.File;

/**
 * Small modding helpers. Everything they make is a normal Codename Engine mod.
 */
class ModTools
{
	static final MOD_FOLDERS:Array<String> = [
		"data/config", "data/states", "data/globals", "data/characters", "data/stages", "songs", "images", "sounds", "music"
	];

	/**
	 * Makes an empty mod with the usual folders and returns its name.
	 * @param modsPath The mods folder, ending with a slash.
	 * @param config Text of the new `modpack.ini`.
	 */
	public static function createMod(modsPath:String, config:String):String
	{
		var name = "my-mod";
		var number = 1;
		while (FileSystem.exists(modsPath + name) || FileSystem.exists(modsPath + name + ".zip"))
			name = "my-mod-" + (++number);
		var root = modsPath + name + "/";
		for (folder in MOD_FOLDERS)
			FileSystem.createDirectory(root + folder);
		File.saveContent(root + "data/config/modpack.ini", config);
		return name;
	}

	/**
	 * Packs a mod folder into a zip that can be shared and dropped into any mods folder.
	 * Files are stored uncompressed and read one at a time. Returns the number of files.
	 */
	public static function zipFolder(source:String, target:String):Int
	{
		var files:Array<String> = [];
		list(source, "", files);
		var output:Output = File.write(target, true);
		var directory = new haxe.io.BytesOutput();
		var offset = 0;
		for (file in files)
		{
			var data = File.getBytes(source + "/" + file);
			var name = Bytes.ofString(file);
			var crc = haxe.crypto.Crc32.make(data);

			output.writeInt32(0x04034B50);
			writeFields(output, crc, data.length, name.length);
			output.write(name);
			output.write(data);

			directory.writeInt32(0x02014B50);
			directory.writeUInt16(20);
			writeFields(directory, crc, data.length, name.length);
			directory.writeUInt16(0); // comment
			directory.writeUInt16(0); // disk
			directory.writeUInt16(0); // internal attributes
			directory.writeInt32(0); // external attributes
			directory.writeInt32(offset);
			directory.write(name);

			offset += 30 + name.length + data.length;
		}
		var records = directory.getBytes();
		output.write(records);
		output.writeInt32(0x06054B50);
		output.writeInt32(0); // disk numbers
		output.writeUInt16(files.length);
		output.writeUInt16(files.length);
		output.writeInt32(records.length);
		output.writeInt32(offset);
		output.writeUInt16(0);
		output.close();
		return files.length;
	}

	/** The part shared by both headers of a zip entry. */
	static function writeFields(output:Output, crc:Int, size:Int, nameLength:Int)
	{
		output.writeUInt16(20); // version
		output.writeUInt16(0x800); // names are UTF-8
		output.writeUInt16(0); // stored
		output.writeUInt16(0); // time
		output.writeUInt16(33); // date: 1980-01-01
		output.writeInt32(crc);
		output.writeInt32(size);
		output.writeInt32(size);
		output.writeUInt16(nameLength);
		output.writeUInt16(0); // extra fields
	}

	static function list(root:String, relative:String, files:Array<String>)
	{
		for (entry in FileSystem.readDirectory(relative == "" ? root : root + "/" + relative))
		{
			if (entry.charAt(0) == ".")
				continue;
			var path = relative == "" ? entry : relative + "/" + entry;
			if (FileSystem.isDirectory(root + "/" + path))
				list(root, path, files);
			else
				files.push(path);
		}
	}
}
#end
