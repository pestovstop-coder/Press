extends RefCounted
## Мягкая тень у основания. Канал R хранит затенение, G — утоптанную землю.
const Field = preload("res://world/field.gd")
const SCALE := 5
const SIDE := Field.HALF * 2 * SCALE
var image := Image.create_empty(SIDE,SIDE,false,Image.FORMAT_RG8)

func stamp(p: Vector2, half_size: Vector2, fade: float, power: float) -> void:
	var center := (p+Vector2.ONE*Field.HALF)*SCALE
	var radius := (half_size+Vector2.ONE*fade)*SCALE
	for y in range(maxi(0,floori(center.y-radius.y)),mini(SIDE,ceili(center.y+radius.y))):
		for x in range(maxi(0,floori(center.x-radius.x)),mini(SIDE,ceili(center.x+radius.x))):
			var offset := (Vector2(x+0.5,y+0.5)-center).abs()/SCALE-half_size
			var distance := offset.max(Vector2.ZERO).length()/fade
			var color := image.get_pixel(x,y)
			color.r = maxf(color.r,power*pow(maxf(0,1.0-distance),3))
			color.g = maxf(color.g,1.0-smoothstep(0,1,distance))
			image.set_pixel(x,y,color)

func bake() -> ImageTexture:
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)
