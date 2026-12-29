"
I am how the worlds of an agent image show their work session: the window title (title and id), the tint of the root, and a label on the top bar.

The label opens a dropdown with what the image knows about its work session ({{gtClass:GtLAgentImageInfo}}) and its actions. The startup sets me from the descriptor and marks every open world ({{gtMethod:GtLWorldMarking>>#markAll}}); a watcher process marks the worlds opened later too ({{gtMethod:GtLWorldMarking>>#startWatching}}). The workbench image marks the worlds again through the control channel when the work session is renamed or recoloured, and opens one marked world or closes them all ({{gtMethod:GtLWorldMarking>>#openOneWorld}}, {{gtMethod:GtLWorldMarking>>#closeAll}}). There is one marking per image, {{gtMethod:GtLWorldMarking class>>#current}}; a label saved in a world by earlier code is replaced, never updated in place.
"
Class {
	#name : 'GtLWorldMarking',
	#superclass : 'Object',
	#instVars : [
		'title',
		'tint',
		'label',
		'watcher',
		'info'
	],
	#classVars : [
		'Current'
	],
	#category : 'Gt4Llm-Workbench-AgentImage-Image',
	#package : 'Gt4Llm-Workbench-AgentImage',
	#tag : 'Image'
}

{ #category : 'accessing' }
GtLWorldMarking class >> current [
	^ Current ifNil: [ Current := self new ]
]

{ #category : 'remote' }
GtLWorldMarking class >> markingSource: aSelector title: aTitle tint: aColor [
	"aSelector is markAll, closeAll or openOneWorld. An agent image whose package has no GtLWorldMarking answers why instead of a compile error: the source looks the class up."

	^ '| aMarking |
aMarking := (Smalltalk at: #GtLWorldMarking ifAbsent: [ self error: ''no GtLWorldMarking: the agent-image package is older than the workbench image'' ]) current.
'
		, (GtLRemoteSource
				to: 'aMarking'
				send: #title:tint:
				with: {aTitle.
						GtLRemoteSource
							expression: (GtLRemoteSource
									to: 'Color'
									send: #fromHexString:
									with: {aColor asHexString})})
		, '.
'
		, (GtLRemoteSource
				to: 'aMarking'
				send: aSelector
				with: #())
]

{ #category : 'constants' }
GtLWorldMarking class >> watchPeriod [
	^ 2 seconds
]

{ #category : 'worlds' }
GtLWorldMarking >> closeAll [
	| theSpaces |
	theSpaces := self openSpaces.
	theSpaces do: [ :each | each close ].
	^ 'closed ' , theSpaces size printString , ' world(s)'
]

{ #category : 'accessing' }
GtLWorldMarking >> info [
	^ info
]

{ #category : 'accessing' }
GtLWorldMarking >> info: anAgentImageInfo [
	info := anAgentImageInfo
]

{ #category : 'building' }
GtLWorldMarking >> labelBackground [
	^ (tint ifNil: [ Color gray ]) darker
]

{ #category : 'building' }
GtLWorldMarking >> labelPadding [
	^ BlInsets
		top: 2
		left: 8
		bottom: 2
		right: 8
]

{ #category : 'marking' }
GtLWorldMarking >> mark: aSpace [
	aSpace title = title ifFalse: [ aSpace title: title ].
	tint ifNotNil: [ aSpace root background: tint ].
	self replaceLabelIn: aSpace
]

{ #category : 'marking' }
GtLWorldMarking >> markAll [
	title ifNil: [ ^ 0 ].
	self openSpaces do: [ :each | self mark: each ].
	^ self openSpaces size
]

{ #category : 'building' }
GtLWorldMarking >> newActionBarFor: aHostElement [
	| aToolbar |
	aToolbar := BrToolbar new
			aptitude: BrGlamorousToolbarAptitude;
			margin: (BlInsets top: 6).
	info imageActions
		do: [ :each | 
			each
				asElement: [ :anElement | aToolbar addItem: anElement ]
				withHostElement: aHostElement ].
	^ aToolbar
]

{ #category : 'building' }
GtLWorldMarking >> newInfoPane [
	| aPane |
	aPane := BrVerticalPane new
			id: #gtlWorkSessionInfo;
			fitContent;
			padding: (BlInsets all: 8).
	info
		ifNil: [ aPane
				addChild: (self
						newInfoRow: 'Session' -> 'no information: the startup has not marked this image').
			^ aPane ].
	info rows do: [ :each | aPane addChild: (self newInfoRow: each) ].
	aPane addChild: (self newActionBarFor: aPane).
	^ aPane
]

{ #category : 'building' }
GtLWorldMarking >> newInfoRow: anAssociation [
	^ BrHorizontalPane new
		fitContent;
		margin: (BlInsets bottom: 2);
		addChild: (BrLabel new
				aptitude: (BrGlamorousLabelAptitude new foreground: Color gray);
				hExact: 100;
				text: anAssociation key);
		addChild: (BrLabel new
				id: (#gtlWorkSessionInfo , anAssociation key asCamelCase) asSymbol;
				aptitude: BrGlamorousLabelAptitude;
				text: anAssociation value asString);
		yourself
]

{ #category : 'building' }
GtLWorldMarking >> newLabel [
	^ BrButton new
		id: #gtlWorkSessionLabel;
		layout: BlLinearLayout horizontal;
		fitContent;
		aptitude: (BrGlamorousButtonLabelAptitude new bold foreground: Color white)
				+ (BrGlamorousWithExplicitDropdownAptitude
						handle: [ self newLabelHandle ]
						content: [ self newInfoPane ]);
		background: self labelBackground;
		padding: self labelPadding;
		constraintsDo: [ :c | 
			c ignoreByLayout.
			c ignored horizontal alignCenter.
			c ignored vertical alignTop ];
		zIndex: 100
]

{ #category : 'building' }
GtLWorldMarking >> newLabelHandle [
	^ BrLabel new
		aptitude: (BrGlamorousLabelAptitude new bold foreground: Color white);
		background: self labelBackground;
		padding: self labelPadding;
		text: label
]

{ #category : 'worlds' }
GtLWorldMarking >> openOneWorld [
	"Not the default world: closing it later must leave the image running."

	| theSpaces aSpace |
	theSpaces := self openSpaces.
	theSpaces
		ifNotEmpty: [ self markAll.
			^ 'a world is open already: marked ' , theSpaces size printString
				, ' world(s)' ].
	aSpace := GtWorld open.
	self mark: aSpace.
	self startWatching.
	^ 'opened 1 marked world'
]

{ #category : 'marking' }
GtLWorldMarking >> openSpaces [
	^ BlParallelUniverse all flatCollect: [ :each | each spaces ]
]

{ #category : 'printing' }
GtLWorldMarking >> printOn: aStream [
	aStream
		nextPutAll: 'Worlds marked as ';
		print: title
]

{ #category : 'marking' }
GtLWorldMarking >> replaceLabelIn: aSpace [
	"A world saved by an earlier agent-image package keeps the label element that package built: it is replaced, never updated in place."

	(aSpace root query // #gtlWorkSessionLabel) all
		do: [ :each | each removeFromParent ].
	aSpace root
		addChild: (self newLabel
				label: label;
				yourself)
]

{ #category : 'marking' }
GtLWorldMarking >> startWatching [
	"Worlds opened after the start get the same marking: the watcher marks every world whose title differs, every two seconds, at background priority."

	(watcher notNil and: [ watcher isTerminated not ]) ifTrue: [ ^ self ].
	watcher := [ [ [ self openSpaces
			do: [ :each | each title = title ifFalse: [ self mark: each ] ] ]
			on: Error
			do: [ :anError | anError messageText traceCr ].
		self class watchPeriod wait ] repeat ]
			forkAt: Processor userBackgroundPriority
			named: 'GtL mark new session worlds'
]

{ #category : 'accessing' }
GtLWorldMarking >> tint [
	^ tint
]

{ #category : 'accessing' }
GtLWorldMarking >> title [
	^ title
]

{ #category : 'accessing' }
GtLWorldMarking >> title: aTitle tint: aColor [
	title := info
			ifNil: [ 'GT — ' , aTitle ]
			ifNotNil: [ :anInfo | anInfo windowTitleFor: aTitle ].
	label := aTitle.
	tint := aColor
]
