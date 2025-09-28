local OrionLib = loadstring(game:HttpGet("https://raw.githubusercontent.com/jensonhirst/Orion/main/source"))()
local CoreGui = game:GetService("CoreGui")

-- CONFIG
local SAVE_PATH = "Trax_Keys/Trax_Spawner"   -- chemin de sauvegarde (certain executors acceptent ce format)
local EXPECTED_KEY_LENGTH = 32               -- longueur attendue de la clé (change si besoin)
local VALID_KEYS = {                         -- liste locale de clés
    "Bypass"
}
local SUCCESS_MESSAGE = "Tu même style"      -- le message affiché quand la clé est valide

-- Fonctions utilitaires sûres (certains executors n'ont pas toutes les fonctions)
local function safe_call(fn, ...)
    if type(fn) ~= "function" then return false end
    local ok, a, b = pcall(fn, ...)
    if not ok then return false end
    return true, a, b
end

local function safe_isfile(path)
    if type(isfile) == "function" then
        local ok, v = pcall(isfile, path)
        if ok then return v end
    end
    return false
end

local function safe_readfile(path)
    if type(readfile) == "function" then
        local ok, v = pcall(readfile, path)
        if ok then return v end
    end
    return nil
end

local function safe_writefile(path, content)
    if type(writefile) == "function" then
        local ok = pcall(function() writefile(path, content) end)
        return ok
    end
    return false
end

local function sanitize_key(text)
    if not text then return "" end
    local k = tostring(text)
    k = k:gsub("%s+", "") -- remove whitespace
    return k
end

local function is_key_format_ok(k)
    if type(k) ~= "string" then return false end
    if EXPECTED_KEY_LENGTH and #k ~= EXPECTED_KEY_LENGTH then return false end
    -- autoriser uniquement alphanumérique
    if not k:match("^[A-Za-z0-9]+$") then return false end
    return true
end

local function save_key(k)
    if not k then return false end
    -- essayer d'abord le chemin complet
    if safe_writefile(SAVE_PATH, k) then return true end
    -- fallback : essayer juste le nom de fichier
    local fallback = SAVE_PATH:match("[^/\\]+$") or SAVE_PATH
    if safe_writefile(tostring(fallback), k) then return true end
    return false
end

local function load_saved_key()
    local content = safe_readfile(SAVE_PATH)
    if not content then
        local fallback = SAVE_PATH:match("[^/\\]+$") or SAVE_PATH
        content = safe_readfile(tostring(fallback))
    end
    if content and type(content) == "string" and #content > 0 then
        return sanitize_key(content)
    end
    return nil
end

-- UI (Orion)
local window = OrionLib:MakeWindow({
    Name = "Trax Spawner",
    HidePremium = false,
    SaveConfig = false,
    IntroEnabled = false
})

local tabGet = window:MakeTab({ Name = "Get Key", Icon = "rbxassetid://104229924295526" })
local tabRedeem = window:MakeTab({ Name = "Redeem", Icon = "rbxassetid://99181785766598" })

tabGet:AddSection({ Name = "Obtenir la clé" })
tabRedeem:AddSection({ Name = "Entrer la clé" })

-- Get Key : simple texte et bouton Copier le lien si setclipboard dispo
local inviteLink = "https://discord.gg/fmqb7UGkyd"
tabGet:AddParagraph("Get Key", "Récupère une clé sur notre Discord.")

tabGet:AddButton({
    Name = "Copier le lien",
    Callback = function()
        if type(setclipboard) == "function" then
            pcall(function() setclipboard(inviteLink) end)
            OrionLib:MakeNotification({ Name = "Copié", Content = "Lien Discord copié", Time = 3 })
            return
        end
        -- fallback : notification simple si pas de setclipboard
        OrionLib:MakeNotification({ Name = "Info", Content = "Impossible de copier automatiquement le lien. Copie manuelle requise.", Time = 4 })
    end
})

-- Redeem : textbox + bouton
local enteredKey = ""
tabRedeem:AddTextbox({
    Name = "Clé",
    Default = "",
    TextDisappear = false,
    Callback = function(text)
        enteredKey = sanitize_key(text)
    end
})

-- zone pour afficher le message de succès (sera remplie dynamiquement)
local successParagraph = nil

local function show_success_message(msg)
    -- clear previous if exists
    if successParagraph then
        -- Orion n'a pas d'API standard pour modifier un paragraphe déjà ajouté,
        -- donc on nettoie l'onglet et ré-ajoute les éléments nécessaires.
        tabRedeem:ClearAllObjects()
        tabRedeem:AddSection({ Name = "Entrer la clé" })
        tabRedeem:AddTextbox({
            Name = "Clé",
            Default = enteredKey or "",
            TextDisappear = false,
            Callback = function(text) enteredKey = sanitize_key(text) end
        })
    end
    successParagraph = tabRedeem:AddParagraph("Succès", tostring(msg))
end

tabRedeem:AddButton({
    Name = "Activer",
    Callback = function()
        -- sanitize + checks
        local k = sanitize_key(enteredKey)
        if not is_key_format_ok(k) then
            OrionLib:MakeNotification({ Name = "Erreur", Content = "Clé invalide (format ou longueur incorrecte).", Time = 3 })
            return
        end

        local valid = false
        for _, v in ipairs(VALID_KEYS) do
            if k == v then
                valid = true
                break
            end
        end

        if valid then
            OrionLib:MakeNotification({ Name = "Clé valide", Content = "Accès accordé.", Time = 2 })
            pcall(function() save_key(k) end)
            show_success_message(SUCCESS_MESSAGE)
        else
            OrionLib:MakeNotification({ Name = "Erreur", Content = "Clé incorrecte.", Time = 3 })
        end
    end
})

-- Auto-load si clé sauvegardée
local saved = load_saved_key()
if saved and is_key_format_ok(saved) then
    for _, v in ipairs(VALID_KEYS) do
        if saved == v then
            enteredKey = saved
            OrionLib:MakeNotification({ Name = "Auto", Content = "Clé sauvegardée valide.", Time = 2 })
            show_success_message(SUCCESS_MESSAGE)
            break
        end
    end
end

OrionLib:Init()
