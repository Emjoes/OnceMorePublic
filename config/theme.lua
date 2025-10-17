local theme = {}

theme.defaultColor = {
	normal   = { bg = { 0.35, 0.25, 0.40, 1.00 }, fg = { 1.00, 1.00, 1.00, 1.00 } },
	hovered  = { bg = { 0.80, 0.40, 0.00, 1.00 }, fg = { 1.00, 1.00, 1.00, 1.00 } },
	active   = { bg = { 0.55, 0.15, 0.00, 1.00 }, fg = { 1.00, 1.00, 1.00, 1.00 } },
}

theme.startColorDayLight = {
	normal   = { bg = { 0.57, 0.32, 0.35, 1.00 }, fg = { 1.00, 1.00, 1.00, 1.00 } },
	hovered  = { bg = { 0.80, 0.40, 0.00, 1.00 }, fg = { 1.00, 1.00, 1.00, 1.00 } },
	active   = { bg = { 0.55, 0.15, 0.00, 1.00 }, fg = { 1.00, 1.00, 1.00, 1.00 } },
}

theme.startColorNightLight = {
	normal   = { bg = { 0.35, 0.25, 0.40, 1.00 }, fg = { 1.00, 1.00, 1.00, 1.00 } },
	hovered  = { bg = { 0.80, 0.40, 0.00, 1.00 }, fg = { 1.00, 1.00, 1.00, 1.00 } },
	active   = { bg = { 0.55, 0.15, 0.00, 1.00 }, fg = { 1.00, 1.00, 1.00, 1.00 } },
}

theme.startColorDay = {
	normal   = { bg = { 0.47, 0.18, 0.20, 1.00 }, fg = { 1.00, 1.00, 1.00, 1.00 } },
	hovered  = { bg = { 0.80, 0.40, 0.00, 1.00 }, fg = { 1.00, 1.00, 1.00, 1.00 } },
	active   = { bg = { 0.55, 0.15, 0.00, 1.00 }, fg = { 1.00, 1.00, 1.00, 1.00 } },
}

theme.startColorNight = {
	normal   = { bg = { 0.20, 0.11, 0.30, 1.00 }, fg = { 1.00, 1.00, 1.00, 1.00 } },
	hovered  = { bg = { 0.80, 0.40, 0.00, 1.00 }, fg = { 1.00, 1.00, 1.00, 1.00 } },
	active   = { bg = { 0.55, 0.15, 0.00, 1.00 }, fg = { 1.00, 1.00, 1.00, 1.00 } },
}

theme.choiceColor = {
	normal   = { bg = { 0.00, 0.00, 0.00, 1.00 }, fg = { 1.00, 1.00, 1.00, 1.00 } },
	hovered  = { bg = { 0.80, 0.40, 0.00, 1.00 }, fg = { 1.00, 1.00, 1.00, 1.00 } },
	active   = { bg = { 0.55, 0.15, 0.00, 1.00 }, fg = { 1.00, 1.00, 1.00, 1.00 } },
}

theme.choiceMadeColor = {
	normal   = { bg = { 0.20, 0.20, 0.20, 1.00 }, fg = { 0.40, 0.40, 0.40, 1.00 } },
	hovered  = { bg = { 0.80, 0.40, 0.00, 1.00 }, fg = { 1.00, 1.00, 1.00, 1.00 } },
	active   = { bg = { 0.55, 0.15, 0.00, 1.00 }, fg = { 1.00, 1.00, 1.00, 1.00 } },
}

theme.color = theme.defaultColor
theme.cornerRadius = 15
theme.alpha = 1

function theme.getColorForState(opt)
	local s = opt.state or "normal"
	return (opt.color and opt.color[opt.state]) or theme.color[s]
end

function theme.drawBox(x,y,w,h, colors, cornerRadius)
	colors = colors or theme.getColorForState(opt)
	cornerRadius = cornerRadius or theme.cornerRadius
	w = math.max(cornerRadius/2, w)
	if h < cornerRadius/2 then
		y,h = y - (cornerRadius - h), cornerRadius/2
	end

	love.graphics.setColor(colors.bg[1], colors.bg[2], colors.bg[3], theme.alpha)
	love.graphics.rectangle("fill", x,y, w,h, cornerRadius)
end

function theme.getVerticalOffsetForAlign(valign, font, h)
	if valign == "top" then
		return 0
	elseif valign == "bottom" then
		return h - font:getHeight()
	end
	
	return (h - font:getHeight()) / 2
end

function theme.Label(text, opt, x,y,w,h)
	text = tostring(text)

	y = y + theme.getVerticalOffsetForAlign(opt.valign, opt.font, h)
	
	if text ~= "" then
		love.graphics.setColor((opt.color and opt.color.normal or {}).fg or theme.color.normal.fg)
		love.graphics.setFont(opt.font)
		love.graphics.printf(text, x+2, y, w-4, opt.align or "center")
	else
		theme.drawBox(x,y,w,h, theme.color.normal, 0)
	end
end

function theme.Button(text, opt, x, y, w, h)
	local c = theme.getColorForState(opt)

	if opt.switched == true then
		theme.drawBox(x, y, w, h, theme.color.hovered, 0)
	elseif opt.switched == false then
		theme.drawBox(x, y, w, h, theme.color.normal, 0)
	else
		theme.drawBox(x, y, w, h, c, opt.cornerRadius)
	end

	if type(text) == "userdata" and text:typeOf("Image") then
		local iw, ih = text:getDimensions()
		local scale = math.min(w / iw, h / ih, 1)
		local dx = (w - iw * scale) / 2
		local dy = (h - ih * scale) / 2
		
		love.graphics.setColor(1, 1, 1, theme.alpha)
		love.graphics.draw(text, x + dx, y + dy, 0, scale, scale)
	else
		love.graphics.setColor(c.fg[1], c.fg[2], c.fg[3], theme.alpha)
		local prevFont = love.graphics.getFont()
		love.graphics.setFont(opt.font)
		y = y + theme.getVerticalOffsetForAlign(opt.valign, opt.font, h)
		love.graphics.printf(tostring(text), x + 2, y, w - 4, opt.align or "center")
		love.graphics.setFont(prevFont)
	end
end

function theme.Checkbox(chk, opt, x,y,w,h)
	local c = theme.getColorForState(opt)
	local th = opt.font:getHeight()

	theme.drawBox(x+h/10,y+h/10,h*.8,h*.8, c, 8)
	love.graphics.setColor(c.fg)
	if chk.checked then
		love.graphics.setLineStyle("smooth")
		love.graphics.setLineWidth(5)
		love.graphics.setLineJoin("bevel")
		love.graphics.line(x+h*.3,y+h*.5, x+h*.45, y+h*.65, x+h*.7, y+h*.3)
	end

	if chk.text then
		love.graphics.setFont(opt.font)
		y = y + theme.getVerticalOffsetForAlign(opt.valign, opt.font, h)
		love.graphics.printf(chk.text, x + h, y, w - h, opt.align or "left")
	end
end

function theme.Slider(fraction, opt, x,y,w,h)
	local xb, yb, wb, hb
	local r =  math.min(w,h) / 2.1
	if opt.vertical then
		x, w = x + w*.25, w*.5
		xb, yb, wb, hb = x, y+h*(1-fraction), w, h*fraction
	else
		y, h = y + h*.25, h*.5
		xb, yb, wb, hb = x,y, w*fraction, h
	end

	local c = theme.color.normal
	theme.drawBox(x,y,w,h, c, 8)
	theme.drawBox(xb,yb,wb,hb, {bg=c.fg}, 8)

	if opt.state ~= nil and opt.state ~= "normal" then
		love.graphics.setColor((opt.color and opt.color.active or {}).fg or theme.color.active.fg)
		if opt.vertical then
			love.graphics.circle("fill", x+wb/2, yb, r)
		else
			love.graphics.circle("fill", x+wb, yb+hb/2, r)
		end
	end
end

function theme.Input(input, opt, x,y,w,h)
	local utf8 = require "utf8"
	theme.drawBox(x,y,w,h, (opt.color and opt.color.normal) or theme.color.normal, opt.cornerRadius)
	x = x + 3
	w = w - 6

	local th = opt.font:getHeight()

	local sx, sy, sw, sh = love.graphics.getScissor()
	love.graphics.setScissor(x-1,y,w+2,h)
	x = x - input.text_draw_offset

	love.graphics.setColor((opt.color and opt.color.normal and opt.color.normal.fg) or theme.color.normal.fg)
	love.graphics.setFont(opt.font)
	love.graphics.print(input.text, x, y+(h-th)/2)

	local tw = opt.font:getWidth(input.text)
	local ctw = opt.font:getWidth(input.candidate_text.text)
	love.graphics.setColor((opt.color and opt.color.normal and opt.color.normal.fg) or theme.color.normal.fg)
	love.graphics.print(input.candidate_text.text, x + tw, y+(h-th)/2)
	
	love.graphics.rectangle("line", x + tw, y+(h-th)/2, ctw, th)

	if opt.hasKeyboardFocus and (love.timer.getTime() % 1) > .5 then
		local ct = input.candidate_text;
		local ss = ct.text:sub(1, utf8.offset(ct.text, ct.start))
		local ws = opt.font:getWidth(ss)
		if ct.start == 0 then ws = 0 end

		love.graphics.setLineWidth(1)
		love.graphics.setLineStyle("rough")
		love.graphics.line(x + opt.cursor_pos + ws, y + (h-th)/2,
		                   x + opt.cursor_pos + ws, y + (h+th)/2)
	end

	love.graphics.setScissor(sx,sy,sw,sh)
end

return theme