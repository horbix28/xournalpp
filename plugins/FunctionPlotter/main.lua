local KAESTCHEN_PT = 14.17  -- 1 Kästchen = 5mm = 14.17pt

local pluginState = {
  -- Function tab
  termX = "t", termY = "x^2",
  tMin = -3, tMax = 3, samples = 100,
  xMin = -3.1, xMax = 3.5, yMin = -0.5, yMax = 10.2,
  xUnit = 1, yUnit = 1, autoFit = false,
  -- Dimensions
  kaestchenPerLEX = 2, kaestchenPerLEY = 2,
  originX = 6, originY = 10,
  -- Appearance
  nurKurve = false,
  drawAxisLines = true, drawAxisLabels = true,
  axisStyle = "plain", lwAxis = 1,
  labelX = "x", labelY = "y",
  drawTicks = true, displayNumbers = true,
  drawGrid = false, gridStyle = "plain", lwGrid = 0.6,
  tickHeight = 4,
}

function initUi()
  app.registerUi({
    ["menu"]      = "Plot function...",
    ["callback"]  = "showDialog",
    ["toolbarId"] = "FUNCTION_PLOTTER",
    ["iconName"]  = "applications-science",
  })
  local sep = package.config:sub(1, 1)
  SourcePath = debug.getinfo(1).source:match("@?(.*" .. sep .. ")")
end

function showDialog()
  local math = require("math")
  local hasLuaxp, luaxp = pcall(require, "luaxp")
  if not hasLuaxp then
    app.openDialog("You should have a copy of the luaxp module inside the plugin folder.", {"OK"}, "", true)
    return
  end

  local hasLuaGObject, lgi = pcall(require, "LuaGObject")
  if not hasLuaGObject then
    local hasLgi
    hasLgi, lgi = pcall(require, "lgi")
    if not hasLgi then
      app.openDialog(
        "You need to have the LuaGObject module or the lgi module installed and included in your Lua package path for using this plugin.",
        {"OK"}, "", true)
      return
    end
  end

  local Gtk    = lgi.require("Gtk", "3.0")
  local assert = lgi.assert
  local builder = Gtk.Builder()
  assert(builder:add_from_file(SourcePath .. "plotter.glade"))
  local ui     = builder.objects
  local dialog = ui.dlgMain

  -- Shared eval-error flag (reset per click, written by eval(), read after sampling)
  local lastEvalError = nil

  -- Coordinate system (set before sampling, used by fitX/fitY)
  local wc, wxpp = {}, {}

  -- ── Helpers ─────────────────────────────────────────────────────

  local function getFactor(unit)
    if unit == "inch"      then return 72
    elseif unit == "cm"    then return 28.34
    elseif unit == "Kästchen" then return KAESTCHEN_PT
    end
    return 1
  end

  local function packRgba(rgba)
    return math.floor(256^2*255*rgba.red + 256*255*rgba.green + 255*rgba.blue),
           math.floor(rgba.alpha*255)
  end

  local function appendStroke(strokes, xcoord, ycoord)
    if #xcoord > 0 then
      table.insert(strokes, {x = xcoord, y = ycoord})
    end
  end

  local function fitX(t)
    return wxpp.width / (wc.xMax - wc.xMin) * (t - wc.xMin) + wxpp.cx - wxpp.width / 2
  end

  local function fitY(t)
    return -wxpp.height / (wc.yMax - wc.yMin) * (t - wc.yMin) + wxpp.cy + wxpp.height / 2
  end

  local function fit(x, y)
    return fitX(x), fitY(y)
  end

  local function preprocess(expr)
    -- implicit multiplication: 2x→2*x, 2(→2*(, )(→)*(
    -- exception: digit+e/E is scientific notation (1e5), leave unchanged
    expr = expr:gsub("(%d)([%a%(])", function(d, c)
      if c == "e" or c == "E" then return nil end
      return d .. "*" .. c
    end)
    expr = expr:gsub("%)([%d%a%(])", ")*%1")
    return expr
  end

  local function eval(f, t)
    local fstr = (f == "x") and ui.entryTermX:get_text() or ui.entryTermY:get_text()
    fstr = preprocess(fstr)
    local parsedExp, cerr = luaxp.compile(fstr)
    if parsedExp == nil then
      if not lastEvalError then lastEvalError = cerr.message end
      return nil
    end
    local context = {t = t, x = t, pi = math.pi, e = math.exp(1)}
    local resultValue, rerr = luaxp.run(parsedExp, context)
    if resultValue == nil then
      if not lastEvalError then lastEvalError = rerr.message end
      return nil
    end
    if luaxp.isNull(resultValue) then return nil end
    return resultValue
  end

  local function interpolate(x0, y0, x1, y1)
    -- Assume (x0, y0) inside, (x1, y1) outside
    local candidates = {}
    if x1 > wc.xMax then
      local t = (wc.xMax - x0) / (x1 - x0)
      table.insert(candidates, {x = wc.xMax, y = y0 + t * (y1 - y0)})
    end
    if x1 < wc.xMin then
      local t = (wc.xMin - x0) / (x1 - x0)
      table.insert(candidates, {x = wc.xMin, y = y0 + t * (y1 - y0)})
    end
    if y1 > wc.yMax then
      local t = (wc.yMax - y0) / (y1 - y0)
      table.insert(candidates, {x = x0 + t * (x1 - x0), y = wc.yMax})
    end
    if y1 < wc.yMin then
      local t = (wc.yMin - y0) / (y1 - y0)
      table.insert(candidates, {x = x0 + t * (x1 - x0), y = wc.yMin})
    end
    for i = 1, #candidates do
      local c = candidates[i]
      if c.x >= wc.xMin and c.x <= wc.xMax and c.y >= wc.yMin and c.y <= wc.yMax then
        return c
      end
    end
  end

  local function applyScale(kaestchenPerLEX, kaestchenPerLEY, originX, originY)
    if kaestchenPerLEX > 0 then wxpp.width  = (wc.xMax - wc.xMin) * kaestchenPerLEX * KAESTCHEN_PT end
    if kaestchenPerLEY > 0 then wxpp.height = (wc.yMax - wc.yMin) * kaestchenPerLEY * KAESTCHEN_PT end
    local scX = wxpp.width  / (wc.xMax - wc.xMin)
    local scY = wxpp.height / (wc.yMax - wc.yMin)
    wxpp.cx = originX * KAESTCHEN_PT + scX * wc.xMin + wxpp.width  / 2
    wxpp.cy = originY * KAESTCHEN_PT - scY * wc.yMin - wxpp.height / 2
  end

  -- ── Main plot action ─────────────────────────────────────────────

  function ui.btnAddGraph.on_clicked()
    lastEvalError = nil

    local tMin    = ui.spbtTMin:get_value()
    local tMax    = ui.spbtTMax:get_value()
    local samples = ui.spbtSamples:get_value()
    local autofit = ui.cbAutoFit:get_active()
    local factor  = getFactor(ui.comboentryUnit:get_text())
    local kaestchenPerLEX = ui.spbtKaestchenPerLEX:get_value()
    local kaestchenPerLEY = ui.spbtKaestchenPerLEY:get_value()
    local originX  = ui.spbtOriginX:get_value()
    local originY  = ui.spbtOriginY:get_value()
    local kurveOnly = ui.cbNurKurve:get_active()

    wc = {
      xMin = ui.spbtXMin:get_value(), xMax = ui.spbtXMax:get_value(), xUnit = ui.spbtXUnit:get_value(),
      yMin = ui.spbtYMin:get_value(), yMax = ui.spbtYMax:get_value(), yUnit = ui.spbtYUnit:get_value(),
    }
    wxpp = {
      width  = ui.spbtWidth:get_value() * factor,
      height = ui.spbtHeight:get_value() * factor,
      cx = 0, cy = 0,
    }

    local xcoord, ycoord, strokes = {}, {}, {}

    if autofit then
      local xMin, xMax, yMin, yMax = 0/0, 0/0, 0/0, 0/0
      local xc, yc = {}, {}
      for i = 0, samples - 1 do
        local t  = tMin + i / (samples - 1) * (tMax - tMin)
        local xt = eval("x", t)
        local yt = eval("y", t)
        local defined = xt ~= nil and yt ~= nil and xt == xt and yt == yt
        if defined then
          xMin = math.min(xt, xMin); xMax = math.max(xt, xMax)
          yMin = math.min(yt, yMin); yMax = math.max(yt, yMax)
          table.insert(xc, xt); table.insert(yc, yt)
        else
          table.insert(xc, nil); table.insert(yc, nil)
        end
      end
      wc.xMin, wc.xMax, wc.yMin, wc.yMax = xMin, xMax, yMin, yMax
      applyScale(kaestchenPerLEX, kaestchenPerLEY, originX, originY)
      for i = 1, #xc do
        if xc[i] ~= nil then
          table.insert(xcoord, fitX(xc[i]))
          table.insert(ycoord, fitY(yc[i]))
        else
          appendStroke(strokes, xcoord, ycoord)
          xcoord, ycoord = {}, {}
        end
      end
    else
      applyScale(kaestchenPerLEX, kaestchenPerLEY, originX, originY)
      local lastInside, last = false, nil
      for i = 0, samples - 1 do
        local t  = tMin + i / (samples - 1) * (tMax - tMin)
        local xt = eval("x", t)
        local yt = eval("y", t)
        local defined = xt ~= nil and yt ~= nil and xt == xt and yt == yt
        local inside  = defined and (wc.xMin <= xt and xt <= wc.xMax and wc.yMin <= yt and yt <= wc.yMax)
        if not defined then
          last = nil; lastInside = false
        elseif inside or lastInside then
          if inside and (last == nil or lastInside) then
            table.insert(xcoord, fitX(xt)); table.insert(ycoord, fitY(yt))
            last = {x = xt, y = yt}; lastInside = true
          elseif inside then
            local p = interpolate(xt, yt, last.x, last.y)
            if p then table.insert(xcoord, fitX(p.x)); table.insert(ycoord, fitY(p.y)) end
            table.insert(xcoord, fitX(xt)); table.insert(ycoord, fitY(yt))
            last = {x = xt, y = yt}; lastInside = true
          elseif lastInside then
            local p = interpolate(last.x, last.y, xt, yt)
            if p then table.insert(xcoord, fitX(p.x)); table.insert(ycoord, fitY(p.y)) end
            appendStroke(strokes, xcoord, ycoord)
            xcoord, ycoord = {}, {}
            last = {x = xt, y = yt}; lastInside = false
          end
        else
          appendStroke(strokes, xcoord, ycoord)
          xcoord, ycoord = {}, {}
          last = {x = xt, y = yt}; lastInside = false
        end
      end
    end
    appendStroke(strokes, xcoord, ycoord)

    if lastEvalError then
      app.openDialog("Fehler in Formel:\n" .. lastEvalError, {"OK"}, "", true)
      return
    end

    local colAxis, alphaAxis = packRgba(ui.colAxis:get_rgba())
    local colGrid, alphaGrid = packRgba(ui.colGrid:get_rgba())
    local axisStyle  = ui.comboentryAxis:get_text()
    local gridStyle  = ui.comboentryGrid:get_text()
    local lwAxis     = ui.spbtLineWidthAxis:get_value()
    local lwGrid     = ui.spbtLineWidthGrid:get_value()
    local tickHeight = ui.spbtTickHeight:get_value()
    local xLabel     = ui.entryLabelX:get_text()
    local yLabel     = ui.entryLabelY:get_text()
    local fontName   = ui.fnt:get_font()
    local fontSize   = ui.fnt:get_font_size()
    local arrowLength = 8
    local mx, my = fit(wc.xMin, wc.yMin)
    local Mx, My = fit(wc.xMax, wc.yMax)
    local x0, y0 = fit(0, 0)

    local drawAxisLines    = ui.cbAxisLines:get_active()
    local drawTicks        = ui.cbTicks:get_active()
    local drawGrid         = ui.cbGrid:get_active()
    local displayNumbers   = ui.cbNumbers:get_active()
    local displayAxisLabels = ui.cbAxisLabels:get_active()

    -- Persist all settings
    pluginState.termX = ui.entryTermX:get_text()
    pluginState.termY = ui.entryTermY:get_text()
    pluginState.tMin  = tMin;  pluginState.tMax     = tMax
    pluginState.samples = samples
    pluginState.xMin  = wc.xMin; pluginState.xMax   = wc.xMax
    pluginState.yMin  = wc.yMin; pluginState.yMax   = wc.yMax
    pluginState.xUnit = wc.xUnit; pluginState.yUnit  = wc.yUnit
    pluginState.autoFit = autofit
    pluginState.kaestchenPerLEX = kaestchenPerLEX
    pluginState.kaestchenPerLEY = kaestchenPerLEY
    pluginState.originX = originX; pluginState.originY = originY
    pluginState.nurKurve       = kurveOnly
    pluginState.drawAxisLines  = drawAxisLines
    pluginState.drawAxisLabels = displayAxisLabels
    pluginState.drawTicks      = drawTicks
    pluginState.displayNumbers = displayNumbers
    pluginState.drawGrid       = drawGrid
    pluginState.lwAxis     = lwAxis;  pluginState.lwGrid = lwGrid
    pluginState.tickHeight = tickHeight
    pluginState.labelX = xLabel; pluginState.labelY = yLabel

    if drawAxisLines and not kurveOnly then
      local xAxis = {x = {mx, Mx}, y = {y0, y0}, lineStyle = axisStyle, color = colAxis, width = lwAxis}
      local yAxis = {x = {x0, x0}, y = {my, My}, lineStyle = axisStyle, color = colAxis, width = lwAxis}
      local xHead = {x = {Mx-arrowLength, Mx, Mx-arrowLength}, y = {y0-.6*arrowLength, y0, y0+.6*arrowLength}, color = colAxis, width = lwAxis, fill = -1}
      local yHead = {x = {x0-.6*arrowLength, x0, x0+.6*arrowLength}, y = {My+arrowLength, My, My+arrowLength}, color = colAxis, width = lwAxis, fill = -1}
      table.insert(strokes, xAxis); table.insert(strokes, yAxis)
      table.insert(strokes, xHead); table.insert(strokes, yHead)
    end

    if drawGrid and not kurveOnly then
      for i = (wc.xMin // wc.xUnit) + 1, (wc.xMax // wc.xUnit) do
        local xv = fitX(i * wc.xUnit)
        table.insert(strokes, {x = {xv, xv}, y = {my, My}, width = lwGrid, lineStyle = gridStyle, color = colGrid})
      end
      for i = (wc.yMin // wc.yUnit) + 1, (wc.yMax // wc.yUnit) do
        local yv = fitY(i * wc.yUnit)
        table.insert(strokes, {x = {mx, Mx}, y = {yv, yv}, width = lwGrid, lineStyle = gridStyle, color = colGrid})
      end
    end

    if drawTicks and not kurveOnly then
      for i = (wc.xMin // wc.xUnit) + 1, (wc.xMax // wc.xUnit) do
        local xv = fitX(i * wc.xUnit)
        if xv >= Mx - 2 * arrowLength then break end
        table.insert(strokes, {x = {xv, xv}, y = {y0 + tickHeight/2, y0 - tickHeight/2}, width = lwAxis, color = colAxis})
      end
      for i = (wc.yMin // wc.yUnit) + 1, (wc.yMax // wc.yUnit) do
        local yv = fitY(i * wc.yUnit)
        if yv <= My + 2 * arrowLength then break end
        table.insert(strokes, {x = {x0 - tickHeight/2, x0 + tickHeight/2}, y = {yv, yv}, width = lwAxis, color = colAxis})
      end
    end

    app.addStrokes({strokes = strokes})
    app.refreshPage()

    local texts = {}
    local PANGO_SCALE = fontSize > 500 and 1024 or 1  -- workaround for lua-lgi bug
    local font = {name = fontName, size = fontSize / PANGO_SCALE}

    if displayNumbers and not kurveOnly then
      for i = (wc.xMin // wc.xUnit) + 1, (wc.xMax // wc.xUnit) do
        local v  = i * wc.xUnit
        local xv = fitX(v)
        if xv >= Mx - 2 * arrowLength then break end
        local text = (v == math.floor(v)) and tostring(math.floor(v)) or tostring(v)
        table.insert(texts, {text = text, font = font, x = xv - font.size/2, y = y0, color = colAxis})
      end
      for i = (wc.yMin // wc.yUnit) + 1, (wc.yMax // wc.yUnit) do
        local v  = i * wc.yUnit
        local yv = fitY(v)
        if yv <= My + 2 * arrowLength then break end
        if v ~= 0 then
          local text = (v == math.floor(v)) and tostring(math.floor(v)) or tostring(v)
          table.insert(texts, {text = text, font = font, x = x0 + tickHeight, y = yv - font.size, color = colAxis})
        end
      end
    end

    if displayAxisLabels and not kurveOnly then
      table.insert(texts, {text = xLabel, font = font, x = fitX(wc.xMax) - font.size, y = y0 + font.size, color = colAxis})
      table.insert(texts, {text = yLabel, font = font, x = x0 - 2 * font.size, y = fitY(wc.yMax) - font.size, color = colAxis})
    end

    app.addTexts({texts = texts})
  end

  -- ── UI callbacks ─────────────────────────────────────────────────

  function ui.btnDiscard.on_clicked()
    dialog:destroy()
  end

  function ui.cbAutoFit.on_toggled()
    local manual = not ui.cbAutoFit:get_active()
    ui.spbtXMin:set_sensitive(manual)
    ui.spbtXMax:set_sensitive(manual)
    ui.spbtYMin:set_sensitive(manual)
    ui.spbtYMax:set_sensitive(manual)
  end

  function ui.cbAxisLines.on_toggled()
    local active = ui.cbAxisLines:get_active()
    ui.colAxis:set_sensitive(active)
    ui.comboAxis:set_sensitive(active)
    ui.spbtLineWidthAxis:set_sensitive(active)
  end

  function ui.cbTicks.on_toggled()
    local active = ui.cbTicks:get_active()
    ui.spbtXUnit:set_sensitive(active)
    ui.spbtYUnit:set_sensitive(active)
    ui.spbtTickHeight:set_sensitive(active)
  end

  function ui.cbGrid.on_toggled()
    local active = ui.cbGrid:get_active()
    ui.colGrid:set_sensitive(active)
    ui.comboGrid:set_sensitive(active)
    ui.spbtLineWidthGrid:set_sensitive(active)
  end

  function ui.btnPageCenter.on_clicked()
    local ok, doc = pcall(app.getDocumentStructure)
    if ok and doc and doc.pages and doc.pages[1] then
      local page = doc.pages[1]
      ui.spbtOriginX:set_value(page.pageWidth  / KAESTCHEN_PT / 2)
      ui.spbtOriginY:set_value(page.pageHeight / KAESTCHEN_PT / 2)
    end
  end

  function ui.btnScreenCenter.on_clicked()
    local scroll = app.getScrollPos()
    local zoom   = app.getZoom()
    local dpi    = app.getDisplayDpi()
    local ptPerPx = 72 / (zoom * dpi)
    ui.spbtOriginX:set_value((scroll.x + scroll.width  / 2) * ptPerPx / KAESTCHEN_PT)
    ui.spbtOriginY:set_value((scroll.y + scroll.height / 2) * ptPerPx / KAESTCHEN_PT)
  end

  -- ── Restore state ─────────────────────────────────────────────────

  ui.entryTermX:set_text(pluginState.termX)
  ui.entryTermY:set_text(pluginState.termY)
  ui.spbtTMin:set_value(pluginState.tMin)
  ui.spbtTMax:set_value(pluginState.tMax)
  ui.spbtSamples:set_value(pluginState.samples)
  ui.spbtXMin:set_value(pluginState.xMin)
  ui.spbtXMax:set_value(pluginState.xMax)
  ui.spbtYMin:set_value(pluginState.yMin)
  ui.spbtYMax:set_value(pluginState.yMax)
  ui.spbtXUnit:set_value(pluginState.xUnit)
  ui.spbtYUnit:set_value(pluginState.yUnit)
  ui.cbAutoFit:set_active(pluginState.autoFit)
  ui.spbtKaestchenPerLEX:set_value(pluginState.kaestchenPerLEX)
  ui.spbtKaestchenPerLEY:set_value(pluginState.kaestchenPerLEY)
  ui.spbtOriginX:set_value(pluginState.originX)
  ui.spbtOriginY:set_value(pluginState.originY)
  ui.cbNurKurve:set_active(pluginState.nurKurve)
  ui.cbAxisLines:set_active(pluginState.drawAxisLines)
  ui.cbAxisLabels:set_active(pluginState.drawAxisLabels)
  ui.cbTicks:set_active(pluginState.drawTicks)
  ui.cbNumbers:set_active(pluginState.displayNumbers)
  ui.cbGrid:set_active(pluginState.drawGrid)
  ui.spbtLineWidthAxis:set_value(pluginState.lwAxis)
  ui.spbtLineWidthGrid:set_value(pluginState.lwGrid)
  ui.spbtTickHeight:set_value(pluginState.tickHeight)
  ui.entryLabelX:set_text(pluginState.labelX)
  ui.entryLabelY:set_text(pluginState.labelY)

  -- Page size hint
  local ok, doc = pcall(app.getDocumentStructure)
  if ok and doc and doc.pages and doc.pages[1] then
    local pw = math.floor(doc.pages[1].pageWidth  / KAESTCHEN_PT)
    local ph = math.floor(doc.pages[1].pageHeight / KAESTCHEN_PT)
    ui.lblPageSize:set_text(string.format("(Seite: ca. %d × %d Kästchen)", pw, ph))
  end

  dialog:show_all()
end
