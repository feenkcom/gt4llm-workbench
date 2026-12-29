"
I show one tool call of a turn ({{gtClass:GtLAgentToolCall}}) on one line of the full chat.

As the ACP chat does, the line has a badge with the tool's name in the colour of its state, its short input, and its state (running, done, failed) with its duration. A click opens the tool call. A call of the agent image's MCP server has a small inspect button that opens the call as the agent image ran it. A call of an MCP server the run did not give the agent (one of the agent's own servers that was not turned off) is flagged as an outside server, as the MCP servers view of the work session counts it. {{gtClass:GtLAgentTurnElement}} shows me.
"
Class {
	#name : 'GtLAgentToolCallElement',
	#superclass : 'BrHorizontalPane',
	#instVars : [
		'toolCall'
	],
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

{ #category : 'initialization' }
GtLAgentToolCallElement >> initialize [
	super initialize.
	self
		hMatchParent;
		vFitContent;
		alignCenterLeft;
		cellSpacing: 6;
		padding: (BlInsets
				top: 1
				left: 2
				bottom: 1
				right: 2);
		geometry: (BlRoundedRectangleGeometry cornerRadius: 3).
	self
		addAptitude: (BrLazyStyleCommonAptitude new
				when: BlElementState hovered
				style: [ :aStyle | aStyle background: (Color gray alpha: 0.1) ]).
	self
		when: BlClickEvent
		do: [ :anEvent | 
			anEvent consumed: true.
			self phlow spawnObject: toolCall ]
]

{ #category : 'initialization' }
GtLAgentToolCallElement >> newBadge [
	^ (self newLabel: toolCall shortName foreground: Color black)
		padding: (BlInsets
				top: 1
				left: 4
				bottom: 1
				right: 4);
		background: (toolCall statusColor alpha: 0.35);
		geometry: (BlRoundedRectangleGeometry cornerRadius: 3);
		id: #toolName
]

{ #category : 'initialization' }
GtLAgentToolCallElement >> newInTheImageButton [
	^ BrButton new
		aptitude: BrGlamorousButtonWithIconAptitude - BrGlamorousButtonExteriorAptitude;
		icon: BrGlamorousVectorIcons inspect;
		label: 'Inspect this call in the agent image';
		beTinySize;
		id: #'tool-call-in-image';
		when: BlClickEvent do: [ :anEvent | anEvent consumed: true ];
		action: [ :aButton | aButton phlow spawnObject: toolCall imageToolCall lookedUp ]
]

{ #category : 'initialization' }
GtLAgentToolCallElement >> newLabel: aString foreground: aColor [
	^ BrLabel new
		aptitude: (BrGlamorousLabelAptitude new
				fontSize: 11;
				foreground: aColor);
		text: aString
]

{ #category : 'initialization' }
GtLAgentToolCallElement >> newOutsideServerFlag [
	^ (self
		newLabel: 'outside server ' , toolCall serverName
		foreground: Color orange darker) id: #outsideServer
]

{ #category : 'initialization' }
GtLAgentToolCallElement >> newStatus [
	^ (self
		newLabel: (toolCall duration
				ifNil: [ toolCall statusText ]
				ifNotNil: [ :aDuration | toolCall statusText , ' · ' , aDuration totalSeconds rounded printString , ' s' ])
		foreground: (toolCall isFailed
				ifTrue: [ Color red darker ]
				ifFalse: [ GtLTextStyles hintColor ])) id: #toolStatus
]

{ #category : 'accessing' }
GtLAgentToolCallElement >> statusString [
	^ (self childWithId: #toolStatus) text asString
]

{ #category : 'accessing' }
GtLAgentToolCallElement >> toolCall [
	^ toolCall
]

{ #category : 'accessing' }
GtLAgentToolCallElement >> toolCall: aToolCall [
	"A call of an MCP server the run did not give the agent (one of the agent's own that was not turned off) carries a flag, as the MCP servers view counts it (strict delivery, DEC-20)."

	toolCall := aToolCall.
	self id: ('tool-call-' , (aToolCall id ifNil: [ 'unknown' ])) asSymbol.
	self removeChildren.
	self addChild: self newBadge.
	aToolCall isOfAnOutsideServer
		ifTrue: [ self addChild: self newOutsideServerFlag ].
	aToolCall isServedByTheAgentImage
		ifTrue: [ self addChild: self newInTheImageButton ].
	self
		addChildren: {self newLabel: aToolCall summary foreground: GtLTextStyles detailColor.
				self newStatus}
]
