tool
extends EditorImportPlugin

var TSVRows = preload("TSVRows.gd")

func get_importer_name():
    return "wareya.tsv"

func get_visible_name():
    return "TSV Import"

func get_recognized_extensions():
    return ["tsv"]

func get_save_extension():
    return "tres"

func get_resource_type():
    return "Resource"

func get_import_options(preset:int) -> Array:
    return []

func get_preset_count() -> int:
    return 0

func get_option_visibility(option:String, options:Dictionary):
    return true

func get_import_order() -> int:
    return 10

func import(source_file:String, save_path:String, options:Dictionary, platform_variants:Array, gen_files:Array):
    var file = File.new()
    if file.open(source_file, File.READ) != OK:
        printerr("Failed read")
        return FAILED
    var file_text:String = file.get_as_text()
    file_text.replace("\r", "")
    file.close()
    
    var rows = []
    for row in file_text.split("\n"):
        var columns = []
        # FIXME look for ""s and escapes
        for column in row.split("\t"):
            if column.is_valid_float():
                columns.push_back(float(column))
            else:
                columns.push_back(column)
                
        rows.push_back(columns)
    
    var out = TSVRows.new()
    out.rows = rows
    var filename = "%s.%s" % [save_path, get_save_extension()]
    return ResourceSaver.save(filename, out)
