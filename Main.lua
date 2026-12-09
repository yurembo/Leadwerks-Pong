-- Leadwerks 5 Pong
-- Standalone application main.lua
-- Создано на основе документации Leadwerks Game Engine 5

Pong = {}

Pong.paddle1Speed = 0.15
Pong.paddle2Speed = 0.14
Pong.paddle1X = 0
Pong.paddle2X = 0
Pong.paddleMinX = -8.0
Pong.paddleMaxX = 8.0
Pong.score1 = 0
Pong.score2 = 0
Pong.ballX = 0
Pong.ballZ = 0
Pong.ballSpeed = 0.2
Pong.ballDirX = 1
Pong.ballDirZ = 0
Pong.ballActive = false
Pong.startTimer = 0

function Pong:Start()
	-- Get displays
	local displays = GetDisplays()

	-- Create window: CreateWindow(title, x, y, width, height, display, style)
	local style = WINDOW_TITLEBAR | WINDOW_CENTER
	self.window = CreateWindow("Pong", 0, 0, 1280, 720, displays[1], style)

	-- Create world
	self.world = CreateWorld()
	self.world:SetGravity(0,0,0)

	-- Create framebuffer: CreateFramebuffer(window)
	self.framebuffer = CreateFramebuffer(self.window)

	-- Create camera: CreateCamera(world)
	-- Документированный паттерн: SetPosition → Turn → Move
	self.camera = CreateCamera(self.world)
	self.camera:SetClearColor(0.1)
	self.camera:SetPosition(0, 30, 0)
	self.camera:SetFov(60)
	self.camera:Turn(90, 0, 0) -- вид сверху вниз

	-- Ambient light via world: world:SetAmbientLight(1)
	self.world:SetAmbientLight(1)

	-- Create directional light for illumination
	light = CreateDirectionalLight(self.world)
	light:SetRotation(45, 35, 0)
	light:SetColor(2)

	-- Create arena
	self:CreateArena()

	-- Create paddles
	self:CreatePaddles()

	-- Create ball
	self:CreateBall()

	-- Create scoreboard
	self:CreateScoreboard()

	-- Reset ball and auto-start
	self:ResetBall()
	Pong.startTimer = self.world:GetTime() + 1.0
	self.ballActive = false
end

function Pong:CreateArena()
	-- Create arena material
	self.arenaMaterial = CreateMaterial()
	self.arenaMaterial:SetColor(0.1, 0.2, 0.15)

	-- Arena floor: 32 wide (X) × 24 deep (Z) — достаточно большое, чтобы не исчезало на краях
	floor = CreateBox(self.world, 32, 0.5, 24)
	floor:SetPosition(0, -0.25, 0)
	floor:SetMaterial(self.arenaMaterial)
	floor:SetCollisionType(COLLISION_SCENE)

	-- Top and bottom boundary walls (solid) — стены по Z
	wallMat = CreateMaterial()
	wallMat:SetColor(0.3, 0.3, 0.3)

	topWall = CreateBox(self.world, 32, 2, 1)
	topWall:SetPosition(0, 0.5, 11.5)
	topWall:SetMaterial(wallMat)
	topWall:SetCollisionType(COLLISION_SCENE)

	bottomWall = CreateBox(self.world, 32, 2, 1)
	bottomWall:SetPosition(0, 0.5, -11.5)
	bottomWall:SetMaterial(wallMat)
	bottomWall:SetCollisionType(COLLISION_SCENE)

	-- Side walls (left/right X)
	leftSide = CreateBox(self.world, 1, 2, 24)
	leftSide:SetPosition(-16.5, 0.5, 0)
	leftSide:SetMaterial(wallMat)
	leftSide:SetCollisionType(COLLISION_SCENE)

	rightSide = CreateBox(self.world, 1, 2, 24)
	rightSide:SetPosition(16.5, 0.5, 0)
	rightSide:SetMaterial(wallMat)
	rightSide:SetCollisionType(COLLISION_SCENE)

	-- Back walls (trigger для гола) — за пределами ракеток
	triggerMat = CreateMaterial()
	triggerMat:SetColor(0.5, 0, 0)

	leftBack = CreateBox(self.world, 1, 2, 24)
	leftBack:SetPosition(-18.5, 0.5, 0)
	leftBack:SetMaterial(triggerMat)
	leftBack:SetCollisionType(COLLISION_TRIGGER)

	rightBack = CreateBox(self.world, 1, 2, 24)
	rightBack:SetPosition(18.5, 0.5, 0)
	rightBack:SetMaterial(triggerMat)
	rightBack:SetCollisionType(COLLISION_TRIGGER)

	-- Center dashed line
	for i = -6, 6 do
		dash = CreateBox(self.world, 0.5, 0.1, 0.15)
		dash:SetPosition(i * 2, 0.05, 0)
		dash:SetColor(0.3, 0.3, 0.3)
	end
end

function Pong:CreatePaddles()
	-- Player 1 paddle (left) — синяя
	self.paddle1Mat = CreateMaterial()
	self.paddle1Mat:SetColor(0.2, 0.5, 1.0)

	self.paddle1 = CreateBox(self.world, 1, 2, 6)
	self.paddle1:SetPosition(-13, 1, 0)
	self.paddle1:SetMaterial(self.paddle1Mat)
	self.paddle1:SetCollisionType(COLLISION_PLAYER)

	-- Player 2 paddle (right, AI) — красная
	self.paddle2Mat = CreateMaterial()
	self.paddle2Mat:SetColor(1.0, 0.3, 0.2)

	self.paddle2 = CreateBox(self.world, 1, 2, 6)
	self.paddle2:SetPosition(13, 1, 0)
	self.paddle2:SetMaterial(self.paddle2Mat)
	self.paddle2:SetCollisionType(COLLISION_PLAYER)
end

function Pong:CreateBall()
	-- Ball material - white
	self.ballMat = CreateMaterial()
	self.ballMat:SetColor(1.0, 1.0, 1.0)

	self.ball = CreateSphere(self.world, 0.5, 16)
	self.ball:SetPosition(0, 1, 0)
	self.ball:SetMaterial(self.ballMat)
	self.ball:SetCollisionType(COLLISION_PROJECTILE)
end

function Pong:CreateScoreboard()
	-- Load font from file path
	self.font = LoadFont("Fonts/arial.ttf")

	-- CreateTile(camera, font, text, fontsize, alignment) — screen-space tile
	-- TEXT_CENTER + TEXT_TOP aligns text at top-center
	-- MidHandle() centers the handle, then we position at top of screen
	self.scoreFont = CreateTile(self.camera, self.font, "0 : 0", 48, TEXT_CENTER + TEXT_TOP)
	self.scoreFont:SetColor(0.8, 0.8, 0.8)
	self.scoreFont:SetHandle(0.5, 0.5)
	self.scoreFont:SetPosition(640, 15, 0)

	-- Status text centered below score
	self.statusFont = CreateTile(self.camera, self.font, "Игрок 1: W/S  |  Компьютер: автоматическое управление", 18, TEXT_CENTER + TEXT_TOP)
	self.statusFont:SetColor(0.6, 0.6, 0.6)
	self.statusFont:SetHandle(0.5, 0.5)
	self.statusFont:SetPosition(640, 60, 0)
end

function Pong:ResetBall()
	self.ballX = 0
	self.ballZ = 0
	self.ballSpeed = 0.2

	-- Random serving direction and angle
	if math.random(0, 1) > 0 then
		self.ballDirX = 1
	else
		self.ballDirX = -1
	end

	-- Random launch angle
	local angle = math.random(-30, 30) * math.pi / 180
	self.ballDirZ = math.tan(angle)

	self.ball:SetPosition(self.ballX, 1, self.ballZ)
end

function Pong:Update()
	-- Handle paddle input
	self:HandleInput()

	-- Update AI
	self:UpdateAI()

	-- Check auto-launch
	if not self.ballActive and Pong.startTimer ~= 0 then
		if self.world ~= nil then
			local now = self.world:GetTime()
			if now >= Pong.startTimer then
				Pong.startTimer = 0
				self.ballActive = true
			end
		end
	end

	-- Update ball if active
	if self.ballActive then
		self:UpdateBall()
	end

	-- Check for restart
	self:CheckRestart()
end

function Pong:HandleInput()
	-- Player 1: W (up) / S (down)
	if self.window:KeyDown(KEY_W) then
		Pong.paddle1X = Pong.paddle1X + Pong.paddle1Speed
		if Pong.paddle1X > Pong.paddleMaxX then Pong.paddle1X = Pong.paddleMaxX end
	end
	if self.window:KeyDown(KEY_S) then
		Pong.paddle1X = Pong.paddle1X - Pong.paddle1Speed
		if Pong.paddle1X < Pong.paddleMinX then Pong.paddle1X = Pong.paddleMinX end
	end

	-- Update paddle 1 position
	self.paddle1:SetPosition(-13, 1, Pong.paddle1X)
end

function Pong:UpdateAI()
	if self.world == nil then return end

	-- AI tracks ball position with delay and imperfection
	if self.ballActive then
		local targetZ = self.ballZ

		-- Simple AI: interpolate paddle position toward ball Z
		local currentZ = Pong.paddle2X
		local diff = targetZ - currentZ

		if math.abs(diff) > 0.1 then
			local moveSpeed = 0.08
			if diff > 0 then
				Pong.paddle2X = Pong.paddle2X + moveSpeed
			else
				Pong.paddle2X = Pong.paddle2X - moveSpeed
			end

			-- Clamp
			if Pong.paddle2X > Pong.paddleMaxX then Pong.paddle2X = Pong.paddleMaxX end
			if Pong.paddle2X < Pong.paddleMinX then Pong.paddle2X = Pong.paddleMinX end
		end
	end

	-- Update paddle 2 position
	self.paddle2:SetPosition(13, 1, Pong.paddle2X)
end

function Pong:UpdateBall()
	-- Move ball
	self.ballX = self.ballX + self.ballDirX * self.ballSpeed
	self.ballZ = self.ballZ + self.ballDirZ * self.ballSpeed

	self.ball:SetPosition(self.ballX, 1, self.ballZ)

	-- Check wall collisions (top/bottom of arena - Z axis)
	-- Arena Z depth is 24, walls at ±11.5, ball radius is 0.5
	-- Ball center must stay within ±11.0 to not penetrate walls
	if self.ballZ > 11.0 then
		self.ballZ = 11.0
		self.ballDirZ = -self.ballDirZ
		self.ball:SetPosition(self.ballX, 1, self.ballZ)
	elseif self.ballZ < -11.0 then
		self.ballZ = -11.0
		self.ballDirZ = -self.ballDirZ
		self.ball:SetPosition(self.ballX, 1, self.ballZ)
	end

	-- Check paddle collisions
	self:CheckPaddleCollision()

	-- Check scoring (ball goes past paddles - X axis)
	if self.ballX < -15 then
		-- Player 2 scores
		Pong.score2 = Pong.score2 + 1
		self:ShowScore()
		self.statusFont:SetText("Компьютер забил! Играется...")
		self:ResetBall()
		self.ballActive = false
		Pong.startTimer = self.world:GetTime() + 0.5
	elseif self.ballX > 15 then
		-- Player 1 scores
		Pong.score1 = Pong.score1 + 1
		self:ShowScore()
		self.statusFont:SetText("Вы забиваете! Играется...")
		self:ResetBall()
		self.ballActive = false
		Pong.startTimer = self.world:GetTime() + 0.5
	end

	-- Speed up slightly over time
	if self.ballSpeed < 0.35 then
		self.ballSpeed = self.ballSpeed + 0.001
	end
end

function Pong:CheckPaddleCollision()
	-- Player 1 paddle collision (left)
	-- Paddle at X=-13, spans X=-13.5 to -12.5, right face at X=-12.5
	-- Ball radius 0.5 → center stops at X=-13.0 (surface - radius)
	-- Paddle Z spans paddle1X ± 3, ball radius 0.5 → collision when |ballZ - paddle1X| < 3.5
	if self.ballDirX < 0 and self.ballX < -12.0 and self.ballX > -14.0 then
		local dz = math.abs(self.ballZ - Pong.paddle1X)
		if dz < 3.5 then
			self.ballDirX = math.abs(self.ballDirX)  -- bounce right
			local hitOffset = (self.ballZ - Pong.paddle1X) / 3.0
			self.ballDirZ = hitOffset * 0.5
			if math.abs(self.ballDirZ) < 0.2 then
				self.ballDirZ = (math.random(0, 1) == 1 and 0.3 or -0.3)
			end
			self.ballX = -13.0  -- push out: paddle right face - ball radius
		end
	end

	-- Player 2 paddle collision (right)
	-- Paddle at X=13, spans X=12.5 to 13.5, left face at X=12.5
	-- Ball radius 0.5 → center stops at X=13.0 (surface + radius)
	-- Paddle Z spans paddle2X ± 3, ball radius 0.5 → collision when |ballZ - paddle2X| < 3.5
	if self.ballDirX > 0 and self.ballX > 12.0 and self.ballX < 14.0 then
		local dz = math.abs(self.ballZ - Pong.paddle2X)
		if dz < 3.5 then
			self.ballDirX = -math.abs(self.ballDirX)  -- bounce left
			local hitOffset = (self.ballZ - Pong.paddle2X) / 3.0
			self.ballDirZ = hitOffset * 0.5
			if math.abs(self.ballDirZ) < 0.2 then
				self.ballDirZ = (math.random(0, 1) == 1 and 0.3 or -0.3)
			end
			self.ballX = 13.0  -- push out: paddle left face + ball radius
		end
	end
end

function Pong:ShowScore()
	self.scoreFont:SetText(tostring(Pong.score1) .. " : " .. tostring(Pong.score2))
end

function Pong:CheckRestart()
	-- Full game reset when score reaches 10
	if self.window:KeyDown(KEY_SPACE) then
		if Pong.score1 >= 10 or Pong.score2 >= 10 then
			Pong.score1 = 0
			Pong.score2 = 0
			self:ShowScore()
			self.statusFont:SetText("Новая игра. Старт...")
			self:ResetBall()
			self.ballActive = false
			Pong.startTimer = self.world:GetTime() + 1.0
		end
	end
end

-- Main entry point
Pong:Start()

-- Main loop
while true do
	Pong:Update()
	Pong.world:Update()
	Pong.world:Render(Pong.framebuffer)
	if Pong.window:Closed() then break end
end
