"
I show one tool call of a turn on one line, as the ACP chat does: a badge with the tool, its short input, and its state (running, done, failed) in colour. A click opens the GtLAgentToolCall with its Input and Result views; for a tool of the session image's MCP server, a small inspect button opens its link to the call the image ran.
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
		label: 'Inspect this call in the session image';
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
GtLAgentToolCallElement >> newStatus [
	^ (self
		newLabel: (toolCall duration
				ifNil: [ toolCall statusText ]
				ifNotNil: [ :aDuration | toolCall statusText , ' · ' , aDuration totalSeconds rounded printString , ' s' ])
		foreground: (toolCall isFailed
				ifTrue: [ Color red darker ]
				ifFalse: [ Color gray ])) id: #toolStatus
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
	toolCall := aToolCall.
	self id: ('tool-call-' , (aToolCall id ifNil: [ 'unknown' ])) asSymbol.
	self removeChildren.
	self addChild: self newBadge.
	aToolCall isServedByTheSessionImage
		ifTrue: [ self addChild: self newInTheImageButton ].
	self
		addChildren: {self newLabel: aToolCall summary foreground: Color darkGray.
				self newStatus}
]
