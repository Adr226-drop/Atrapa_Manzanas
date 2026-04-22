-- =============================================================
-- JUEGO DEL LORO Y LAS MANZANAS
-- =============================================================

-- 1. CONFIGURACIÓN INICIAL
display.setStatusBar(display.HiddenStatusBar)
local CX, CY = display.contentCenterX, display.contentCenterY
local W, H = display.contentWidth, display.contentHeight
math.randomseed(os.time())

-- 2. VARIABLES DE JUEGO Y ESCALA
local gameActive = true
local score = 0
local timeLeft = 30 -- Tiempo inicial en segundos

local minSide = math.min(W, H)
local SAFE_MARGIN = math.floor(minSide * 0.06)
local birdSize = math.floor(minSide * 0.22)
local appleSize = math.floor(minSide * 0.16)
local HIT_PAD = math.floor(minSide * 0.02)

-- 3. CARGA DE RECURSOS (FONDO Y AUDIO)
local fondo = display.newImageRect("bosque.jpg", W, H)
fondo.x, fondo.y = CX, CY

local biteSound = audio.loadSound("Bite.mp3")
local gameOverSound = audio.loadSound("GameOver.mp3")

-- 4. INTERFAZ DE USUARIO (UI)
local scoreTxt = display.newText({
    text = "Manzanas: 0",
    x = SAFE_MARGIN,
    y = SAFE_MARGIN,
    font = native.systemFontBold,
    fontSize = math.floor(minSide * 0.05)
})
scoreTxt.anchorX, scoreTxt.anchorY = 0, 0

local timeTxt = display.newText({
    text = "Tiempo: " .. timeLeft,
    x = W - SAFE_MARGIN,
    y = SAFE_MARGIN,
    font = native.systemFontBold,
    fontSize = math.floor(minSide * 0.05)
})
timeTxt.anchorX, timeTxt.anchorY = 1, 0

-- 5. CONFIGURACIÓN DEL PERSONAJE (BIRD)
local birdGroup = display.newGroup()
birdGroup.x, birdGroup.y = CX, CY

local birdA = display.newImageRect(birdGroup, "parrot-a.png", birdSize, birdSize)
local birdB = display.newImageRect(birdGroup, "parrot-b.png", birdSize, birdSize)
birdB.alpha = 0

-- Animación de aleteo
local flapState = false
timer.performWithDelay(160, function()
    if not gameActive then return end
    flapState = not flapState
    transition.cancel(birdA)
    transition.cancel(birdB)
    
    if flapState then
        transition.to(birdA, { time=120, alpha=1 })
        transition.to(birdB, { time=120, alpha=0 })
    else
        transition.to(birdA, { time=120, alpha=0 })
        transition.to(birdB, { time=120, alpha=1 })
    end
end, 0)

-- 6. CONFIGURACIÓN DE LA MANZANA
local apple = display.newImageRect("apple.png", appleSize, appleSize)
local appleBusy = false

local function randomApplePosition()
    apple.x = math.random(SAFE_MARGIN, W - SAFE_MARGIN)
    apple.y = math.random(SAFE_MARGIN * 2, H - SAFE_MARGIN)
end
randomApplePosition()

-- 7. LÓGICA DE COLISIONES Y PUNTAJE
local function hit(a, b)
    local A, B = a.contentBounds, b.contentBounds
    return not (
        (A.xMax + HIT_PAD) < (B.xMin - HIT_PAD) or
        (A.xMin - HIT_PAD) > (B.xMax + HIT_PAD) or
        (A.yMax + HIT_PAD) < (B.yMin - HIT_PAD) or
        (A.yMin - HIT_PAD) > (B.yMax + HIT_PAD)
    )
end

local function biteApple()
    if appleBusy or not gameActive then return end
    appleBusy = true
    
    score = score + 1
    scoreTxt.text = "Manzanas: " .. score
    
    audio.play(biteSound)
    apple.fill = { type="image", filename="apple2.png" }
    
    -- Efecto visual al comer
    transition.to(apple, { time=100, xScale=1.2, yScale=1.2, onComplete=function()
        transition.to(apple, { time=100, xScale=1, yScale=1 })
    end})

    timer.performWithDelay(500, function()
        if gameActive then
            apple.fill = { type="image", filename="apple.png" }
            randomApplePosition()
            appleBusy = false
        end
    end)
end

-- 8. SISTEMA DE TIEMPO Y GAME OVER
local function endGame()
    gameActive = false
    audio.play(gameOverSound)
    
    -- Pantalla de Game Over
    local overlay = display.newRect(CX, CY, W, H)
    overlay:setFillColor(0, 0, 0, 0.6)
    
    local overTxt = display.newText({
        text = "¡GAME OVER!",
        x = CX, y = CY - 40,
        font = native.systemFontBold,
        fontSize = math.floor(minSide * 0.1)
    })
    overTxt:setFillColor(1, 0.2, 0.2)
    
    local finalScore = display.newText({
        text = "Puntaje Final: " .. score,
        x = CX, y = CY + 40,
        font = native.systemFont,
        fontSize = math.floor(minSide * 0.06)
    })
end

local function updateTimer()
    if timeLeft > 0 and gameActive then
        timeLeft = timeLeft - 1
        timeTxt.text = "Tiempo: " .. timeLeft
        if timeLeft <= 5 then timeTxt:setFillColor(1, 0, 0) end
    elseif timeLeft <= 0 and gameActive then
        endGame()
    end
end
timer.performWithDelay(1000, updateTimer, 0)

-- 9. MOVIMIENTO Y BUCLE PRINCIPAL
local targetX, targetY = CX, CY
local SMOOTH = 0.12
local BOB_SPEED, BOB_AMP = 0.08, 12
local TILT_MAX = 25
local t = 0

local function clamp(val, min, max)
    if val < min then return min end
    if val > max then return max end
    return val
end

Runtime:addEventListener("touch", function(event)
    if gameActive then
        targetX, targetY = event.x, event.y
    end
end)

Runtime:addEventListener("enterFrame", function()
    if not gameActive then return end
    
    t = t + 1
    
    -- Movimiento suavizado
    local dx = targetX - birdGroup.x
    local dy = targetY - birdGroup.y
    birdGroup.x = birdGroup.x + dx * SMOOTH
    birdGroup.y = birdGroup.y + dy * SMOOTH
    
    -- Efecto de balanceo (Seno) y rotación
    birdGroup.y = birdGroup.y + math.sin(t * BOB_SPEED) * BOB_AMP
    birdGroup.rotation = clamp(dx * 0.3, -TILT_MAX, TILT_MAX)
    
    -- Revisar colisión
    if not appleBusy and hit(birdGroup, apple) then
        biteApple()
    end
end)