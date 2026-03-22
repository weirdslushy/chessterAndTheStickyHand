world = {}

function world:load()
	-- Simple Tiled Implementation Library
	sti = require 'libraries/sti'

	tilemap = sti('map/ntmap.lua')
	npcs = require 'map/npcs'

	for k,v in pairs(npcs) do
		v.talks = 0
	end

	gravity = 1.5
	terminalVelocity = 35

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
	pl.gravity = gravity
	pl.sprite = love.graphics.newImage('sprites/bogosbinted.png')
	pl.spriteOffsetX = -8
	pl.spriteOffsetY = -10
	pl.grounded = false
	pl.grappling = false
	pl.grabbing = false
	pl.anchorX = nil
	pl.anchorY = nil
	pl.heldEnemy = nil
	pl.dialogue = nil
	pl.speaking = false

	cam = {}
	cam.x = 0
	cam.y = 0
	cam.vx = 0
	cam.offsetX = 0
	cam.offsetY = 0
	cam.xDir = 0

	textAmount = 0
	pageNum = 1
	currentText = nil

	jHeld = false -- used to prevent the player from holding to jump

	bg = love.graphics.newImage('sprites/homebg.png')
	tileset = love.graphics.newImage('sprites/ktiles.png')
	boko = love.graphics.newImage('sprites/boko.jpg')
	redpng = love.graphics.newImage('sprites/red.png')
	dl_box = love.graphics.newImage('sprites/dialogue-box.png')
	markerSprite = love.graphics.newImage('sprites/markerbeta.png')

	hdx = 0 -- (sticky) Hand Direction X
	hdy = 0 -- (sticky) Hand Direction Y

	-- enemies
	enemies = {
		{
			type = "marker",
			sprite = markerSprite,
			x = 1280,
			y = 448,
			w = 64,
			h = 64,
			vx = 0,
			vy = 0,
			speed = 2,
			gravity = gravity,
			iDir = 1, -- intended direction. left: -1,  right: 1
			hp = 1,
			grounded = false,
			isGrabbed = false,
			isHeld = false
		}
	}
end

function world:update()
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

		if btn("r") then
			--[[pl.x = 500
			pl.y = 0
			cam.offsetX = 0
			cam.offsetY = 0]]
			world:load()
		end

		-- move left and right :) !
		-- moves the player by one pixel in the direction they're going
		-- until they hit a block or travel the same amount of pixels as their x velocity.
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
		-- if you hit something and you are travelling down
		-- then the game assumes you are on the ground.
		pl.grounded = false

		if pl.vy ~= 0 then
			pl.yDir = pl.vy/math.abs(pl.vy)
			for i = 1, math.abs(pl.vy) do
				if isColliding(pl.x,pl.y+pl.yDir) then
					pl.vy = 0
					if pl.yDir == 1 then
						pl.grounded = true
					end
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
			pl.vy = pl.vy + pl.gravity
		end

		-- Move the camera vertically when the player gets too close to the edge of the screen
		if pl.y-cam.y + pl.h > 550 then cam.y = cam.y + pl.y - cam.y - 550 + pl.h end
		if pl.y-cam.y < 350 then cam.y = cam.y + pl.y - cam.y - 350 end

		stickyHand()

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

	updateEnemies()

	--frameCounter = 0
end

function world:draw()
	love.graphics.draw(bg,-1200-cam.x,-cam.y,0,3)
	tilemap:draw(-cam.x,-cam.y)
	love.graphics.print("Hello World", 400 - cam.x, 300 - cam.y)

	for i, enemy in pairs(enemies) do
		if enemy.hp > 0 then
			love.graphics.draw(enemy.sprite, enemy.x - cam.x, enemy.y - cam.y)
			love.graphics.print(enemy.iDir)
		end
	end

	-- player!!1!11!!1!
	love.graphics.draw(pl.sprite, pl.x - cam.x + pl.spriteOffsetX - pl.w/2, pl.y - cam.y + pl.spriteOffsetY - pl.w/2) 

	if pl.anchorX ~= nil then
		love.graphics.line(pl.x-cam.x,pl.y-cam.y,pl.anchorX-cam.x,pl.anchorY-cam.y)
		love.graphics.draw(redpng, pl.anchorX-cam.x-4, pl.anchorY-cam.y-4)
	end

	if pl.heldEnemy ~= nil then
		love.graphics.line(pl.x-cam.x,pl.y-cam.y,pl.heldEnemy.x+pl.heldEnemy.w/2-cam.x,pl.heldEnemy.y+pl.heldEnemy.h/2-cam.y)
		love.graphics.draw(redpng,pl.heldEnemy.x+pl.heldEnemy.w/2-cam.x-4,pl.heldEnemy.y+pl.heldEnemy.h/2-cam.y-4)
	end

	if pl.speaking then
		love.graphics.draw(dl_box,400,550)
		love.graphics.print(string.gsub(string.sub(currentText,1,textAmount),"|",""),450,600,0,2,2)
	end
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

function isNpcColliding(x,y,w,h)
	output = false
	for i, obj in pairs(tilemap.layers[3].objects) do
		if x < obj.x + obj.width and x + w - 1 > obj.x and y < obj.y + obj.height and y + h - 1> obj.y then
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

function stickyHand()
	if mouse.lmb then
		if pl.anchorX == nil and pl.anchorY == nil and pl.heldEnemy == nil then
			setGrapple()
			setGrab()
		elseif pl.anchorX ~= nil and pl.anchorY ~= nil then
			setGrapple()
		else
			setGrab()
		end

		if pl.grappling then
			pl.gravity = 0
		end

		if pl.anchorX ~= nil and pl.anchorY ~= nil --[[and pl.anchorX ~= 0 and pl.anchorY ~= 0]] then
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

		if pl.heldEnemy ~= nil then
			-- edx = enemy direction x, hdy = enemy direction y
			xDif = mouse.x + cam.x - pl.heldEnemy.x - pl.heldEnemy.w/2
			yDif = mouse.y + cam.y - pl.heldEnemy.y - pl.heldEnemy.h/2
			edx = xDif/math.max(math.abs(xDif), math.abs(yDif))
			edy = yDif/math.max(math.abs(xDif), math.abs(yDif))

			if pl.heldEnemy.xDir ~= nil and pl.heldEnemy.xDir ~= 0 then
				pl.heldEnemy.iDir = pl.heldEnemy.xDir
			end

			if pl.heldEnemy.isHeld then
				ogx = pl.heldEnemy.x
				ogy = pl.heldEnemy.y

				-- move x to cursor until collision with block
				pl.heldEnemy.xDir = xDif/math.abs(xDif)
				for i = 1, math.abs(xDif) do
					if isNpcColliding(pl.heldEnemy.x + pl.heldEnemy.xDir, pl.heldEnemy.y, pl.heldEnemy.w, pl.heldEnemy.h) then
						pl.heldEnemy.isHeld = false
						break
					else
						pl.heldEnemy.x = pl.heldEnemy.x + pl.heldEnemy.xDir
					end
				end

				-- move y to cursor until collision with block
				pl.heldEnemy.yDir = yDif/math.abs(yDif)
				for i = 1, math.abs(yDif) do
					if isNpcColliding(pl.heldEnemy.x, pl.heldEnemy.y + pl.heldEnemy.yDir, pl.heldEnemy.w, pl.heldEnemy.h) then
						pl.heldEnemy.isHeld = false
						break
					else
						pl.heldEnemy.y = pl.heldEnemy.y + pl.heldEnemy.yDir
					end
				end
				pl.heldEnemy.vx = pl.heldEnemy.x - ogx
				pl.heldEnemy.vy = pl.heldEnemy.y - ogy
			else
				-- change the x velocity
				if edx > 0 then
					if pl.heldEnemy.vx < edx * 30 then
						pl.heldEnemy.vx = pl.heldEnemy.vx + edx*10 --math.floor(edx*10)/2.5
					end
				elseif edx < 0 then
					if pl.heldEnemy.vx > edx * 30 then
						pl.heldEnemy.vx = pl.heldEnemy.vx + edx*10 --math.floor(edx*10)/2.5
					end
				end

					-- change the y velocity
				if edy > 0 then
					if pl.heldEnemy.vy < edy * 30 then
						pl.heldEnemy.vy = pl.heldEnemy.vy + edy*10 --math.floor(edy*10)/2.5
					end
				elseif edy < 0 then
					if pl.heldEnemy.vy > edy * 30 then
						pl.heldEnemy.vy = pl.heldEnemy.vy + edy*10 --math.floor(edy*10)/2.5
					end
				end
				
				-- if the sticky hand is going to go past the mouse,
				-- make it clamp to the mouse's position.
				if xDif < 0 and pl.heldEnemy.x + pl.heldEnemy.vx < mouse.x + cam.x - pl.heldEnemy.w/2 then
					pl.heldEnemy.vx = xDif
					pl.heldEnemy.isHeld = true
				end
				if xDif > 0 and pl.heldEnemy.x + pl.heldEnemy.vx > mouse.x + cam.x - pl.heldEnemy.w/2 then
					pl.heldEnemy.vx = xDif
					pl.heldEnemy.isHeld = true
				end
				if yDif < 0 and pl.heldEnemy.y + pl.heldEnemy.vy < mouse.y + cam.y - pl.heldEnemy.h/2 then
					pl.heldEnemy.vy = yDif
					pl.heldEnemy.isHeld = true
				end
				if yDif > 0 and pl.heldEnemy.y + pl.heldEnemy.vy > mouse.y + cam.y - pl.heldEnemy.h/2 then
					pl.heldEnemy.vy = yDif
					pl.heldEnemy.isHeld = true
				end
			end
		end
	else
		pl.grappling = false
		pl.grabbing = false
		anchorFound = false
		enemyFound = false
		pl.anchorX = nil
		pl.anchorY = nil
		if pl.heldEnemy ~= nil then
			pl.heldEnemy.isGrabbed = false
			pl.heldEnemy.isHeld = false
		end
		pl.heldEnemy = nil
		pl.gravity = gravity
	end
end

function setGrapple()
	mouseOffX = mouse.x-(pl.x-cam.x)
	mouseOffY = mouse.y-(pl.y-cam.y)
	gDirX = mouseOffX/math.max(math.abs(mouseOffX),math.abs(mouseOffY))
	gDirY = mouseOffY/math.max(math.abs(mouseOffX),math.abs(mouseOffY))
	for  i = 1, 700 do
		if anchorFound then
			break
  		end
		ix = pl.x + gDirX*i
		iy = pl.y + gDirY*i
		for idx, obj in pairs(tilemap.layers[3].objects) do
			if ix >= obj.x and ix <= obj.x + obj.width and iy >= obj.y and iy <= obj.y + obj.height then
				if ix - cam.x >= 0 and iy - cam.y >= 0 and ix - cam.x < canvasWidth and iy - cam.y < canvasHeight then
					pl.grappling = true
					anchorFound = true
					pl.anchorX = math.floor(ix)
					pl.anchorY = math.floor(iy)
				end
			end
		end
	end
end

function setGrab()
	mouseOffX = mouse.x-(pl.x-cam.x)
	mouseOffY = mouse.y-(pl.y-cam.y)
	gDirX = mouseOffX/math.max(math.abs(mouseOffX),math.abs(mouseOffY))
	gDirY = mouseOffY/math.max(math.abs(mouseOffX),math.abs(mouseOffY))
	for  i = 1, 700 do
		if enemyFound then
			break
  		end
		ix = pl.x + gDirX*i
		iy = pl.y + gDirY*i
		for idx, enemy in pairs(enemies) do
			greaterX = ix
			if ix >= enemy.x and ix <= enemy.x + 64 and iy >= enemy.y and iy <= enemy.y + 64 and ix - cam.x >= 0 and iy - cam.y >= 0 then
				if pl.anchorX == nil and pl.anchorY == nil then
					pl.grabbing = true
					pl.grappling = false
					enemyFound = true
					enemy.isGrabbed = true
					enemy.gravity = 0
					pl.anchorX = nil
					pl.anchorY = nil
					pl.heldEnemy = enemy
				elseif math.abs(ix - pl.x) < math.abs(pl.anchorX - pl.x) and math.abs(iy - pl.y) < math.abs(pl.anchorY - pl.y) then
					pl.grabbing = true
					pl.grappling = false
					enemyFound = true
					enemy.isGrabbed = true
					enemy.gravity = 0
					pl.anchorX = nil
					pl.anchorY = nil
					pl.heldEnemy = enemy
				end
			end
		end
	end
end

function updateEnemies()
	for i, enemy in pairs(enemies) do
		if enemy.hp > 0 and enemy.isGrabbed == false then
			enemy.collided = false
			if enemy.iDir == -1 then
				for idx, obj in pairs(tilemap.layers[3].objects) do
					if enemy.x > obj.x and enemy.x < obj.x + obj.width and enemy.y + 64 >= obj.y and enemy.y + 64 <= obj.y + obj.height then
						enemy.vx = -enemy.speed
						enemy.collided = true
						break
					end
				end
			else
				for idx, obj in pairs(tilemap.layers[3].objects) do
					if enemy.x + 63 > obj.x and enemy.x + 63 < obj.x + obj.width and enemy.y + 64 >= obj.y and enemy.y + 64 <= obj.y + obj.height then
						enemy.vx = enemy.speed
						enemy.collided = true
						break
					end
				end
			end
			if enemy.collided == false then
				print("asdf")
				enemy.iDir = enemy.iDir * -1
			end
		end

		if enemy.isHeld == false then
			if enemy.vx ~= 0 then
				enemy.xDir = enemy.vx/math.abs(enemy.vx)
				for i = 1, math.abs(enemy.vx) do
					if isNpcColliding(enemy.x+enemy.xDir,enemy.y,64,64) then
						enemy.vx = enemy.xDir * -enemy.speed
						enemy.iDir = enemy.iDir * -1
						break
					else
						enemy.x = enemy.x + enemy.xDir
					end
				end
			end

			enemy.grounded = false

			if enemy.vy ~= 0 then
				enemy.yDir = enemy.vy/math.abs(enemy.vy)
				for i = 1, math.abs(enemy.vy) do
					if isNpcColliding(enemy.x,enemy.y+enemy.yDir,64,64) then
						enemy.vy = 0
						if enemy.yDir == 1 then
							enemy.grounded = true
						end
						break
					else
						enemy.y = enemy.y + enemy.yDir
					end
				end
			end
		end

		if enemy.grounded == false and enemy.isGrabbed == false and enemy.vy < terminalVelocity then
			enemy.vy = enemy.vy + gravity
		end
		if enemy.grounded and enemy.isGrabbed == false then
			enemy.vx = enemy.iDir * enemy.speed
		end
	end
end
