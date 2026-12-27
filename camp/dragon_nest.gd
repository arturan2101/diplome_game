class_name DragonNest
extends Node2D
## The drawn placeholder of the dragon's nest in the camp (stage 63) until its art comes:
## a ring of twigs, with the egg in it until the first dragon is bought.

@export var twig_color: Color = Color(0.42, 0.28, 0.16)
@export var inside_color: Color = Color(0.25, 0.17, 0.1)
@export var egg_color: Color = Color(0.9, 0.82, 0.68)
@export var spot_color: Color = Color(0.75, 0.35, 0.25)
@export var radius: float = 11.0

var has_egg: bool = false


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.6))
	draw_circle(Vector2.ZERO, radius, inside_color)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 24, twig_color, 4.0)
	draw_set_transform(Vector2(0.0, -5.0), 0.0, Vector2(0.8, 1.0))
	if has_egg:
		draw_circle(Vector2.ZERO, 7.0, egg_color)
		draw_circle(Vector2(-2.0, -2.0), 1.5, spot_color)
		draw_circle(Vector2(3.0, 2.0), 1.2, spot_color)
	draw_set_transform(Vector2.ZERO)
