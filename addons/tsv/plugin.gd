tool
extends EditorPlugin

var import_plugin:EditorImportPlugin

func _enter_tree():
    add_custom_type("TSVRows","TextFile",preload("TSVRows.gd"),null)
    import_plugin = preload("tsv.gd").new()
    add_import_plugin(import_plugin)

func _exit_tree():
    remove_custom_type("TSVRows")
    remove_import_plugin(import_plugin)
    import_plugin = null
