local _, ns = ...

local Theme = {}

Theme.COLORS = {
  canvas={0.035294,0.047059,0.062745,0.985}, panel={0.070588,0.090196,0.113725,1},
  card={0.109804,0.137255,0.172549,1}, surface={0.133333,0.164706,0.203922,1},
  selected={0.156863,0.200000,0.254902,1}, accent_selected={0.160784,0.129412,0.086275,1},
  border={0.227451,0.274510,0.333333,1}, accent={1.000000,0.537255,0.023529,1},
  accent_text={0.078431,0.090196,0.105882,1}, teal={0.160784,0.827451,0.768627,1},
  success={0.270588,0.901961,0.678431,1}, text={0.952941,0.964706,0.980392,1},
  muted={0.549020,0.603922,0.690196,1}, count_pill={0.270,0.150,0.035,1},
  danger={0.95,0.30,0.28,1}, warning={1.00,0.70,0.20,1},
}

Theme.BACKDROP = {
  bgFile="Interface\\Buttons\\WHITE8X8",
  edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",
  tile=true, tileSize=16, edgeSize=14,
  insets={left=4,right=4,top=4,bottom=4},
}

Theme.FONTS = {
  title="GameFontNormalLarge", button="GameFontHighlight",
  small="GameFontHighlightSmall", input="ChatFontNormal",
}

local function color(target, method, value)
  if target and target[method] then target[method](target, unpack(value)) end
end

function Theme.ButtonTextColor() return Theme.COLORS.text end

function Theme.ApplySurface(frame, fill, border)
  if frame.SetBackdrop then frame:SetBackdrop(Theme.BACKDROP) end
  color(frame, "SetBackdropColor", Theme.COLORS[fill or "card"])
  color(frame, "SetBackdropBorderColor", Theme.COLORS[border or "border"])
  return frame
end

function Theme.Button(parent, label, options)
  options = options or {}
  local create = options.createFrame or _G.CreateFrame
  local button = create("Button", options.name, parent, "BackdropTemplate")
  if button.SetSize then button:SetSize(options.width or 100, options.height or 28) end
  Theme.ApplySurface(button, "card", "border")
  local text = button.CreateFontString and button:CreateFontString(nil, "OVERLAY", Theme.FONTS.button)
  if text then
    text:SetPoint("CENTER"); text:SetText(label or ""); color(text, "SetTextColor", Theme.COLORS.text)
  end
  button._flatLabel, button._selected, button._emphasis = text, false, false
  function button:SetFlatSelected(value)
    self._selected = value and true or false
    color(self, "SetBackdropColor", Theme.COLORS[self._selected and "accent_selected" or (self._emphasis and "accent" or "card")])
    color(self, "SetBackdropBorderColor", Theme.COLORS[self._selected and "accent" or "border"])
  end
  function button:SetFlatEmphasis(value)
    self._emphasis = value and true or false
    color(self, "SetBackdropColor", Theme.COLORS[self._emphasis and "accent" or (self._selected and "accent_selected" or "card")])
    color(self, "SetBackdropBorderColor", Theme.COLORS[self._emphasis and "accent" or (self._selected and "accent" or "border")])
  end
  if button.SetScript then
    button:SetScript("OnEnter", function(self) color(self, "SetBackdropBorderColor", Theme.COLORS.accent) end)
    button:SetScript("OnLeave", function(self)
      color(self, "SetBackdropBorderColor", Theme.COLORS[self._selected and "accent" or "border"])
    end)
    if options.onClick then button:SetScript("OnClick", options.onClick) end
  end
  return button
end

function Theme.Toggle(parent, label, selected, options)
  local button = Theme.Button(parent, label, options)
  button:SetFlatSelected(selected)
  return button
end

if ns then ns.Blessings = ns.Blessings or {}; ns.Blessings.UITheme = Theme end
return Theme
