extends Node3D

const Props := preload("res://script/story/tape_props.gd")
const OFF := preload("res://assets/story/lesed/screen_no_signal.png")
const STATIC := preload("res://assets/story/lesed/screen_static.png")
var screen := ShaderMaterial.new()


func _ready() -> void:
	screen.shader = preload("res://assets/story/lesed/crt_screen.gdshader")
	screen.set_shader_parameter("frames", OFF)
	screen.set_shader_parameter("snap_resolution", Vector2(768, 432))
	screen.set_shader_parameter("brightness", 0.8)
	Props.apply_materials($CRT, screen)
	Props.apply_materials($VCR)


func tune(channel: Texture2D) -> void:
	screen.set_shader_parameter("frames", channel)
