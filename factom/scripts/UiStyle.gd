extends Reference
# Cria estilos 9-patch a partir de uma imagem sem vãos (ex.: 7x7 = canto 3 + borda 1 + canto 3).

# margin = tamanho do canto em pixels da imagem. pixel_scale amplia sem borrar,
# para combinar com o resto da arte (use Sprites.PIXEL_SCALE).
static func nine(tex, margin = 3, pixel_scale = 1):
	var s = int(pixel_scale)
	var t = tex
	if s > 1:
		var img = tex.get_data()
		img.resize(img.get_width() * s, img.get_height() * s, Image.INTERPOLATE_NEAREST)
		t = ImageTexture.new()
		t.create_from_image(img, 0)
	var sb = StyleBoxTexture.new()
	sb.texture = t
	sb.margin_left = margin * s
	sb.margin_right = margin * s
	sb.margin_top = margin * s
	sb.margin_bottom = margin * s
	return sb

# Copia o estilo multiplicando a cor (hover mais claro, pressed mais escuro, com uma imagem só)
static func tinted(sb, color):
	var d = sb.duplicate()
	d.modulate_color = color
	return d

# Aplica os estados em um Button
static func apply(b, normal, hover = null, pressed = null):
	b.add_stylebox_override("normal", normal)
	b.add_stylebox_override("hover", hover if hover != null else normal)
	b.add_stylebox_override("pressed", pressed if pressed != null else normal)
	b.add_stylebox_override("disabled", normal)
	b.add_stylebox_override("focus", StyleBoxEmpty.new())
