
function love.load()
	love.graphics.setDefaultFilter("nearest", "nearest")

	settings = require 'settings'

	love.window.setFullscreen(true)
	--love.window.setMode(1200,900)
	canvasWidth = settings.canvasWidth
	canvasHeight = settings.canvasHeight

	canvas = love.graphics.newCanvas(canvasWidth,canvasHeight)

	-- the game will update each tick. 1/60 means the game should run at 60 fps*.
	tickLength = 1/60 --length of tick in seconds
	frameCounter = 0.0

	-- Simple Tiled Implementation Library
	sti = require 'libraries/sti'

	tilemap = sti('map/ntmap.lua')
	npcs = require 'map/npcs'

	pl = {}
	pl.x = 500
	pl.y = 100
	pl.w = 48
	pl.h = 58
	pl.speed = 12
	pl.xDir = 0
	pl.yDir = 0
	pl.vx = 0
	pl.vy = 0
	pl.sprite = love.graphics.newImage('sprites/bogosbinted.png')
	pl.spriteOffsetX = -8
	pl.spriteOffsetY = -10
	pl.grounded = false
	pl.grappling = false
	pl.anchorX = nil
	pl.anchorY = nil
	pl.dialogue = nil
	pl.speaking = false

	gravity = 1.5
	terminalVelocity = 35

	cam = {}
	cam.x = 0
	cam.y = 0
	cam.vx = 0
	cam.offsetX = 0
	cam.offsetY = 0
	cam.xDir = 0

	stchr = love.graphics.getHeight()/canvasHeight -- Screen To Canvas Height Ratio (TM)
	mouse = {}
	mouse.x = love.mouse.getX()/stchr
	mouse.y = love.mouse.getY()/stchr

	love.mouse.setVisible(false)

	textAmount = 0
	pageNum = 1
	currentText = nil

	jHeld = false -- used to prevent the player from holding to jump
	lmbHeld = false

	bg = love.graphics.newImage('sprites/homebg.png')
	tileset = love.graphics.newImage('sprites/ktiles.png')
	boko = love.graphics.newImage('sprites/boko.jpg')
	redpng = love.graphics.newImage('sprites/red.png')
	cursor = love.graphics.newImage('sprites/scbeta.png')
	cursorDown = love.graphics.newImage('sprites/scbdown.png')
	dl_box = love.graphics.newImage('sprites/dialogue-box.png')

	hdx=0
	hdy=0
end

function love.update(dt)
	frameCounter = frameCounter + dt
	if frameCounter >= tickLength then

		mouse.x = love.mouse.getX()/stchr
		mouse.y = love.mouse.getY()/stchr
		mouse.lmb = love.mouse.isDown(1)
		mouse.rmb = love.mouse.isDown(2)

		-- movement code begins
		if pl.speaking == false then
			if pl.grappling == false then
				if btn("a") or btn("left") then
					if pl.vx > -pl.speed then
						pl.vx = pl.vx - 2
					end
					if cam.offsetX > -150 and cam.vx > -10 and isColliding(pl.x, pl.y) == false and isColliding(pl.x+pl.w, pl.y) == false then
						cam.vx = cam.vx - 1
					end
				elseif btn("d") or btn("right") then
					if pl.vx < pl.speed then
						pl.vx = pl.vx + 2
					end
					if cam.offsetX < 150 and cam.vx < 10 and isColliding(pl.x+pl.w, pl.y) == false and isColliding(pl.x, pl.y) == false then
						cam.vx = cam.vx + 1
					end
				else
					if pl.vx > 0 then
						pl.vx = pl.vx - 2
					elseif pl.vx < 0 then
						pl.vx = pl.vx + 2
					end
					if cam.vx > 0 then
						cam.vx = cam.vx - 1
					elseif cam.vx < 0 then
						cam.vx = cam.vx + 1
					end
				end

				if btn("space") or btn("z") then
					if pl.grounded and jHeld == false then
						pl.vy = -24
						jHeld = true
					end
				else
					jHeld = false
				end
			end

			if btn("escape") then
				love.window.close()
			end

			if btn("r") then
				pl.x = 500
				pl.y = 0
				cam.offsetX = 0
				cam.offsetY = 0
			end

			-- move left and right :) !
			if pl.vx ~= 0 then
				pl.xDir = pl.vx/math.abs(pl.vx)
				for i = 1, math.abs(pl.vx) do
					if isColliding(pl.x+pl.xDir,pl.y) then
						pl.vx = 0
						break
					else
						pl.x = pl.x + pl.xDir
					end
				end
			end

			if math.abs(pl.vx) < 2 and pl.grappling == false then
				pl.vx = 0
			end

			-- Move Up And Down.
			pl.grounded = false

			if pl.vy ~= 0 then
				pl.yDir = pl.vy/math.abs(pl.vy)
				for i = 1, math.abs(pl.vy) do
					if isColliding(pl.x,pl.y+pl.yDir) then
						pl.vy = 0
						if pl.yDir == 1 then pl.grounded = true end
						break
					else
						pl.y = pl.y + pl.yDir
					end
				end
			end

			if cam.offsetX < -150 and cam.offsetX > -200 and cam.vx < 0 then
				cam.vx = cam.vx + 2
			end
			if cam.offsetX > 150 and cam.offsetX < 200 and cam.vx > 0 then
				cam.vx = cam.vx - 2
			end
			if isColliding(pl.x + pl.xDir, pl.y) and math.abs(cam.vx) > 0 then
				cam.vx = cam.vx - 1 * pl.xDir
			end

			cam.offsetX = cam.offsetX + cam.vx
			cam.x = math.floor(pl.x + pl.w/2 + cam.offsetX - canvasWidth/2)


			if pl.grounded == false and pl.vy < terminalVelocity then
				pl.vy = pl.vy + gravity
			end

			-- Move the camera vertically when the player gets too close to the edge of the screen
			if pl.y-cam.y + pl.h > 550 then cam.y = cam.y + pl.y - cam.y - 550 + pl.h end
			if pl.y-cam.y < 350 then cam.y = cam.y + pl.y - cam.y - 350 end

			-- STICKY HAND (tm)
			if mouse.lmb then
				grapple()
				if pl.grappling then
					gravity = 0
				end
				if pl.anchorX ~= nil and pl.anchorY ~= nil and pl.anchorX ~= 0 and pl.anchorY ~= 0 then
					-- hdx = hand direction x, hdy = hand direction y
					hdx = (pl.anchorX - pl.x)/math.max(math.abs(pl.anchorX - pl.x), math.abs(pl.anchorY - pl.y))
					hdy = (pl.anchorY - pl.y)/math.max(math.abs(pl.anchorX - pl.x), math.abs(pl.anchorY - pl.y))

					-- change the x velocity
					if hdx > 0 then
						if pl.vx < hdx * 25 then
							pl.vx = pl.vx + math.floor(hdx*10)/5
						end
					elseif hdx < 0 then
						if pl.vx > hdx * 25 then
							pl.vx = pl.vx + math.floor(hdx*10)/5
						end
					end

					-- change the y velocity
					if hdy > 0 then
						if pl.vy < hdy * 25 then
							pl.vy = pl.vy + math.floor(hdy*10)/5
						end
					elseif hdy < 0 then
						if pl.vy > hdy * 25 then
							pl.vy = pl.vy + math.floor(hdy*10)/5
						end
					end
				end
			else
				pl.grappling = false
				anchorFound = false
				pl.anchorX = nil
				pl.anchorY = nil
				gravity = 1.5
			end
		end
		-- movement code ends

		if mouse.rmb and pl.speaking == false then
			for i, obj in pairs(tilemap.layers[4].objects) do
				ixp = pl.x - pl.w
				iyp = pl.y - pl.h
				if ixp < obj.x + obj.width and ixp + pl.w*2 > obj.x and iyp < obj.y + obj.height and iyp + pl.h*2 > obj.y then
					print("colliding")
					for k,v in pairs(npcs) do
						if v.id == obj.id then
							pl.speaking = true
							pl.dialogue = v
						end
					end
				end
			end
		end

		if pl.speaking then
			currentText = pl.dialogue.text[pl.dialogue.talks+1][pageNum]
			if textAmount < string.len(currentText) then
				textAmount = textAmount + 1
				if mouse.lmb and lmbHeld == false then
					textAmount = string.len(currentText)
				end
			elseif mouse.lmb and lmbHeld == false then
				if pageNum == #pl.dialogue.text[pl.dialogue.talks+1] then
					pl.speaking = false
					currentText = nil
					if pl.dialogue.talks < #pl.dialogue.text - 1 then
						pl.dialogue.talks = pl.dialogue.talks + 1
					end
				else
					pageNum = pageNum + 1
					textAmount = 0
				end
			end
		end
		if pl.speaking == false then
			textAmount = 0
			pageNum = 1
		end

		-- make sure the lmb held code is at the bottom of update
		-- so that you are actually able to use right click functions.
		if mouse.lmb then
			lmbHeld = true
		else
			lmbHeld = false
		end

		--frameCounter = 0
	end
end

function love.draw()
	if frameCounter >= tickLength then
		love.graphics.setCanvas(canvas)
		love.graphics.clear()

		love.graphics.draw(bg,-1200-cam.x,-cam.y,0,3)
		tilemap:draw(-cam.x,-cam.y)
		love.graphics.print("Hello World", 400 - cam.x, 300 - cam.y)

		-- player!!1!11!!1!
		love.graphics.draw(pl.sprite, pl.x - cam.x + pl.spriteOffsetX - pl.w/2, pl.y - cam.y + pl.spriteOffsetY - pl.w/2) 

		if pl.anchorX ~= nil then
			love.graphics.line(pl.x-cam.x,pl.y-cam.y,pl.anchorX-cam.x,pl.anchorY-cam.y)
			love.graphics.draw(redpng, pl.anchorX-cam.x-4, pl.anchorY-cam.y-4)
		end
		
		if mouse.lmb then
			love.graphics.draw(cursorDown,mouse.x,mouse.y,0,2)
		else
			love.graphics.draw(cursor,mouse.x,mouse.y,0,2)
		end

		if pl.speaking then
			love.graphics.draw(dl_box,400,550)
			love.graphics.print(string.gsub(string.sub(currentText,1,textAmount),"|",""),450,600,0,2,2)
		end


		frameCounter = 0
	end

	magic = (love.graphics.getWidth()-(canvasWidth*(love.graphics.getHeight()/canvasHeight)))/3
	-- the magic number that centers the canvas
	-- aka half the difference between the screen size and the size of the game window.

	-- yes i know the divisor SHOULD be 2 BUT
	-- for SOME REASON and ONLY WHEN YOU ARE DRAWING SOMETHING
	-- it thinks the screen is 1920 * 1440 (4:3) and stretches anything you draw.
	-- so a rectangle 380 pixels wide would actually be 507 pixels wide
	-- (which is 506.66666666666666... rounded up)


	love.graphics.setCanvas()

	love.graphics.push()
	love.graphics.scale(love.graphics.getHeight()/canvasHeight)
	love.graphics.draw(canvas,magic,0)
	love.graphics.pop()
end

function btn(b)
	return love.keyboard.isDown(b)
end

function isColliding(x,y)
	output = false
	xp = x - pl.w/2
	yp = y - pl.h/2
	for i, obj in pairs(tilemap.layers[3].objects) do
		if xp + pl.w > obj.x and xp < obj.x + obj.width and yp + pl.h > obj.y and yp < obj.y + obj.height then
			output = true
		end
	end
	return output
end

function getAngle(a,b,ogx,ogy)
	r = 0
	if a == 0 and b == 0 then
		return
	end

	if a == 0 and b > 0 then
		r = 0
	elseif a == 0 and b < 0 then
		r = math.pi
	elseif b == 0 and a > 0 then
		r = math.pi/2
	elseif b == 0 and a < 0 then
		r = math.pi*1.5
	elseif a>b then
		r = math.acos(a / math.abs(b))
	else
		r  = math.asin(b / math.abs(a))
	end
	
	return r
end

function grapple()
	mouseOffX = mouse.x-(pl.x-cam.x)
	mouseOffY = mouse.y-(pl.y-cam.y)
	gDirX = mouseOffX/math.max(math.abs(mouseOffX),math.abs(mouseOffY))
	gDirY = mouseOffY/math.max(math.abs(mouseOffX),math.abs(mouseOffY))
	for  i = 1, 800 do
		if anchorFound then
			break
  		end
		ix = pl.x + gDirX*i
		iy = pl.y + gDirY*i
		for idx, obj in pairs(tilemap.layers[3].objects) do
			if ix >= obj.x and ix <= obj.x + obj.width and iy >= obj.y and iy<= obj.y + obj.height then
				pl.grappling = true
				anchorFound = true
				pl.anchorX = math.floor(ix)
				pl.anchorY = math.floor(iy)
			end
		end
	end
end