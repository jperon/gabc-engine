-- Port of Exsurge.Titles.ts (40a2f01).

js = require "exsurge.js"
oop = require "exsurge.oop"
core = require "exsurge.core"
{ :Rect } = core
D = require "exsurge.drawing"
{ :ChantLayoutElement, :QuickSvg, :Subtitle, :Supertitle, :TextLeftRight, :Title, :A } = D

Titles = oop.extend ChantLayoutElement, {
  init: (self, ctxt, score, options) ->
    ChantLayoutElement.init self
    options = {} if options == nil
    self.score = score
    self\setSupertitle ctxt, options.supertitle
    self\setTitle ctxt, options.title
    self\setSubtitle ctxt, options.subtitle
    self\setTextLeft ctxt, options.textLeft
    self\setTextRight ctxt, options.textRight

  setBoundsX: (self, ctxt, elementName, width) ->
    element = self[elementName]
    switch ctxt.textStyles[elementName].alignment
      when "left"
        element.textAnchor = "start"
        element.bounds.x = 0
      when "right"
        element.textAnchor = "end"
        element.bounds.x = width
      else
        element.textAnchor = "middle"
        element.bounds.x = width / 2

  layoutTitles: (self, ctxt, width) ->
    self.bounds = Rect.new 0, 0, 0, 0
    y = 0
    for key in *{ "supertitle", "title", "subtitle" }
      element = self[key]
      continue unless element
      y += element.padding ctxt if y != 0
      element\recalculateMetrics ctxt
      element\setMaxWidth ctxt, width
      self\setBoundsX ctxt, key, width
      element.bounds.y = y
      self.bounds\union element.bounds
      element.bounds.y += element.origin.y
      y += element.bounds.height + element.padding(ctxt)
    finalY = y
    textLeft = self.score.overrideTextLeft or self.textLeft
    if textLeft
      textLeft\recalculateMetrics ctxt
      textLeft.bounds.y = y
      self.bounds\union textLeft.bounds
      textLeft.bounds.y += textLeft.origin.y
      finalY = y + textLeft.bounds.height + textLeft.padding(ctxt)
    if self.textRight
      self.textRight\recalculateMetrics ctxt
      self.textRight.bounds.x = width
      self.textRight.bounds.y = y
      self.bounds\union self.textRight.bounds
      self.textRight.bounds.y += self.textRight.origin.y
      finalY = math.max finalY, y + self.textRight.bounds.height + self.textRight.padding(ctxt)
    finalY

  setSupertitle: (self, ctxt, text) -> self.supertitle = if text then Supertitle.new(ctxt, text) else nil
  setTitle: (self, ctxt, text) -> self.title = if text then Title.new(ctxt, text) else nil
  setSubtitle: (self, ctxt, text) -> self.subtitle = if text then Subtitle.new(ctxt, text) else nil
  setTextLeft: (self, ctxt, text) -> self.textLeft = if text then TextLeftRight.new(ctxt, text, "textLeft") else nil
  setTextRight: (self, ctxt, text) -> self.textRight = if text then TextLeftRight.new(ctxt, text, "textRight") else nil

  hasSupertitle: (self) -> js.truthy self.supertitle
  hasTitle: (self) -> js.truthy self.title
  hasSubtitle: (self) -> js.truthy self.subtitle
  hasTextLeft: (self) -> js.truthy self.textLeft
  hasTextRight: (self) -> js.truthy self.textRight

  -- Éléments présents, sans trou : la longueur d'une table à trous dépend de
  -- l'interpréteur (LuaJIT perdait l'annotation sans lettrine, Lua 5.4 non).
  elements: (self) ->
    list = {}
    add = (element) -> list[#list + 1] = element if element
    add self.supertitle
    add self.title
    add self.subtitle
    add self.score.overrideTextLeft or self.textLeft
    add self.textRight
    list

  createSvgFragment: (self, ctxt) ->
    fragment = {}
    for element in *self\elements!
      fragment[#fragment + 1] = element\createSvgFragment ctxt
    QuickSvg.createFragment "g", A("class", "Titles"), table.concat(fragment)
}

return { :Titles }
