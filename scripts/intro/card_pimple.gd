extends IntroCard
## Card 3: his face from very close, only forehead, eyes and nose (he talks here, so the
## still mouth stays out of the picture), with the one big pimple on his forehead. It
## stays where it is and breathes: it swells and shrinks a little, its cream too, and
## it blushes while swollen (IntroPimple).

## The face image's scale and where its point FOCUS sits in the base area.
const FACE_SCALE := 1.75
const FOCUS := Vector2(453, 470)
const FOCUS_AT := Vector2(360, 640)
## The mouth of the face image begins here (face image units): hidden below.
const MOUTH_TOP := 832.0
## How big the pimple is drawn here, in face image units.
const RADIUS := 74.0
const SKIN_BELOW := Color("f8d0b8")


## The pimple's centre in base area coordinates: it does not move.
func pimple_center() -> Vector2:
	return _to_area(IntroPimple.FACE_SPOT)


## The pimple's radius in base area pixels: it breathes.
func pimple_radius() -> float:
	return IntroPimple.radius_at(RADIUS * FACE_SCALE, time)


## The radius of its cream in base area pixels.
func cream_radius() -> float:
	return IntroPimple.cream_radius_at(RADIUS * FACE_SCALE, time)


## True if `point` of the face image shows on a screen of the base area's size.
func shows(point: Vector2) -> bool:
	return Rect2(Vector2.ZERO, AREA).has_point(_to_area(point))


func _to_area(point: Vector2) -> Vector2:
	return FOCUS_AT + (point - FOCUS) * FACE_SCALE


func _draw_background(rect: Rect2) -> void:
	draw_rect(rect, Color("f6e2c8"))


func _draw_picture() -> void:
	var face := IntroPaint.face()
	var top_left := _to_area(Vector2.ZERO)
	# The image down to where the mouth begins; a taller screen sees plain skin below.
	var crop := Rect2(Vector2.ZERO, Vector2(IntroPaint.FACE_SIZE.x, MOUTH_TOP))
	var factor := Vector2(face.get_size()) / IntroPaint.FACE_SIZE
	draw_texture_rect_region(
		face,
		Rect2(top_left, crop.size * FACE_SCALE),
		Rect2(crop.position * factor, crop.size * factor)
	)
	var below := _to_area(Vector2(0, MOUTH_TOP))
	var rect := visible_rect()
	var cheeks := Rect2(
		_to_area(Vector2(150, 0)).x, below.y - 1.0, 606.0 * FACE_SCALE, rect.end.y - below.y + 1.0
	)
	draw_rect(cheeks, SKIN_BELOW)
	IntroPimple.draw(self, pimple_center(), RADIUS * FACE_SCALE, time)
