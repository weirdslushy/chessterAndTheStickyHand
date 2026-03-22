
function love.load()
	love.graphics.setDefaultFilter("nearest", "nearest")

	settings = require 'settings'
	require 'world'

	love.window.setFullscreen(true)
	--love.window.setMode(1200,900)
	canvasWidth = settings.canvasWidth
	canvasHeight = settings.canvasHeight

	canvas = love.graphics.newCanvas(canvasWidth,canvasHeight)

	-- the game will update each tick. 1/60 means the game should run at 60 fps*.
	tickLength = 1/60 --length of tick in seconds
	frameCounter = 0.0

	stchr = love.graphics.getHeight()/canvasHeight -- Screen To Canvas Height Ratio (TM)

	love.mouse.setVisible(false)

	mouse = {}
	mouse.x = love.mouse.getX()/stchr
	mouse.y = love.mouse.getY()/stchr

	lmbHeld = false

	scene = "menu"
	worldInit = false

	cursor = love.graphics.newImage('sprites/scbeta.png')
	cursorDown = love.graphics.newImage('sprites/scbdown.png')
	playSprite = love.graphics.newImage('sprites/playbeta.png')

	buttons = {
		{
			name = "play",
			x = 50,
			y = 50,
			w = 100,
			h = 50,
			sprite = playSprite
		}
	}
end

function love.update(dt)
	if love.keyboard.isDown("escape") then
		love.event.quit()
	end

	mouse.x = love.mouse.getX()/stchr
	mouse.y = love.mouse.getY()/stchr
	mouse.lmb = love.mouse.isDown(1)
	mouse.rmb = love.mouse.isDown(2)

	if worldInit == false and scene == "world" then
		world:load()
		worldInit = true
	end

	if love.keyboard.isDown("p") and scene == "menu" then
		scene = "world"
	end

	frameCounter = frameCounter + dt
	if frameCounter >= tickLength then
		if scene == "world" and worldInit then
			world:update()
		end

		if scene == "menu" then
			if mouse.lmb and lmbHeld == false then
				for i, btn in pairs(buttons) do
					if mouse.x > btn.x and mouse.x < btn.x + btn.w and mouse.y > btn.y and mouse.y < btn.y + btn.h then
						if btn.name == "play" then
							scene = "world"
						end
					end
				end
			end
		end

		-- make sure the lmb held code is at the bottom of update
		-- so that you are actually able to use right click functions.
		if mouse.lmb then
			lmbHeld = true
		else
			lmbHeld = false
		end
	end
end

function love.draw()
	if frameCounter >= tickLength then
		love.graphics.setCanvas(canvas)
		love.graphics.clear()

		if scene == "world" and worldInit then
			world:draw()
		end

		if scene == "menu" then
			for i, btn in pairs(buttons) do
				love.graphics.draw(btn.sprite, btn.x, btn.y)
			end
		end

		if mouse.lmb then
			love.graphics.draw(cursorDown,mouse.x,mouse.y,0,2)
		else
			love.graphics.draw(cursor,mouse.x,mouse.y,0,2)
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