"
I am how the worlds of an agent image show their work session: the window title (title and id), the tint of the root, and the work session button at the right end of each world's toolbar.

The button ({{gtMethod:GtLWorldMarking>>#newWorkSessionButton}}) says the title, else the id, cut when it is long, with both whole in its tooltip. Its colour is the work session's marker colour darkened until its white text reads ({{gtMethod:GtLWorkSessionAppearance class>>#colorForWhiteText:}}), and darker still while hovered or pressed. A click opens a dropdown with what the image knows about its work session ({{gtClass:GtLAgentImageInfo}}) and its actions. Each world element keeps me ({{gtMethod:GtLWorldMarking>>#showButtonIn:}}) and its toolbar asks me for the button through a world action ({{gtMethod:GtWorldElement>>#gtLWorkSessionButtonActionFor:}}).

The startup sets me from the descriptor and marks every open world ({{gtMethod:GtLWorldMarking>>#markAll}}); a watcher process marks the worlds opened later too ({{gtMethod:GtLWorldMarking>>#startWatching}}). The workbench image marks the worlds again through the control channel when the work session is renamed or recoloured; the button then takes its colour from the descriptor's appearance as the session folder has it ({{gtMethod:GtLWorldMarking>>#title:tint:}}). It also opens one marked world or closes them all ({{gtMethod:GtLWorldMarking>>#openOneWorld}}, {{gtMethod:GtLWorldMarking>>#closeAll}}). There is one marking per image, {{gtMethod:GtLWorldMarking class>>#current}}; a label that earlier agent-image code put on the top bar, also one a saved world kept, is removed when I mark ({{gtMethod:GtLWorldMarking>>#removeEarlierLabelIn:}}).
"
Class {
	#name : 'GtLWorldMarking',
	#superclass : 'Object',
	#instVars : [
		'title',
		'tint',
		'label',
		'buttonColor',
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
GtLWorldMarking class >> maximumButtonLabelSize [
	^ 28
]

{ #category : 'constants' }
GtLWorldMarking class >> watchPeriod [
	^ 2 seconds
]

{ #category : 'constants' }
GtLWorldMarking class >> worldElementKey [
	"Where a marked world's GtWorldElement keeps me, for its toolbar's work session button (GtWorldElement>>#gtLWorkSessionButtonActionFor:)."

	^ #gtlWorldMarking
]

{ #category : 'accessing' }
GtLWorldMarking >> buttonColor [
	^ buttonColor ifNil: [ GtLWorkSessionAppearance colorForWhiteText: Color gray ]
]

{ #category : 'accessing' }
GtLWorldMarking >> buttonColor: aColor [
	buttonColor := aColor
]

{ #category : 'building' }
GtLWorldMarking >> buttonLabelText [
	"The work session's title, else its id, cut with … so that the button stays short."

	| aSize |
	aSize := self class maximumButtonLabelSize.
	label ifNil: [ ^ '' ].
	^ label size <= aSize
		ifTrue: [ label ]
		ifFalse: [ (label first: aSize - 1) , '…' ]
]

{ #category : 'building' }
GtLWorldMarking >> buttonPadding [
	^ BlInsets
		top: 4
		left: 10
		bottom: 4
		right: 10
]

{ #category : 'building' }
GtLWorldMarking >> buttonTooltipText [
	"The title whole, and the id under it when the title is not the id."

	| anId |
	anId := info ifNotNil: [ :anInfo | anInfo sessionId ].
	^ (anId isNil or: [ anId = label ])
		ifTrue: [ 'Work session ' , label asString ]
		ifFalse: [ 'Work session ' , label asString , String cr , anId ]
]

{ #category : 'worlds' }
GtLWorldMarking >> closeAll [
	| theSpaces |
	theSpaces := self openSpaces.
	theSpaces do: [ :each | each close ].
	^ 'closed ' , theSpaces size printString , ' world(s)'
]

{ #category : 'accessing' }
GtLWorldMarking >> hoveredButtonColor [
	^ self buttonColor darker
]

{ #category : 'accessing' }
GtLWorldMarking >> info [
	^ info
]

{ #category : 'accessing' }
GtLWorldMarking >> info: anAgentImageInfo [
	info := anAgentImageInfo
]

{ #category : 'marking' }
GtLWorldMarking >> mark: aSpace [
	"The window title, the tint of the root, and the work session button in the toolbar of each world element of aSpace. A label that earlier agent-image code put on the top bar, also one a saved world kept, is removed."

	aSpace title = title ifFalse: [ aSpace title: title ].
	tint ifNotNil: [ aSpace root background: tint ].
	self removeEarlierLabelIn: aSpace.
	(aSpace root query // GtWorldElement) all
		do: [ :each | self showButtonIn: each ]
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
GtLWorldMarking >> newButtonHandle [
	^ self newButtonShaped: (BrButton new aptitude: self newButtonLabelAptitude)
]

{ #category : 'building' }
GtLWorldMarking >> newButtonLabelAptitude [
	"White bold text in every state: the label aptitude sets its foreground per state, so the colours are set as its state colours. The background darkens while hovered or pressed, so the button answers the mouse as GT's buttons do; white text reads better on it still."

	^ (BrGlamorousButtonLabelAptitude new
		bold;
		defaultColor: Color white;
		hoveredColor: Color white;
		pressedColor: Color white;
		yourself)
		+ (BrLazyStyleCommonAptitude new
				default: [ :aStyle | aStyle background: self buttonColor ];
				hovered: [ :aStyle | aStyle background: self hoveredButtonColor ];
				pressed: [ :aStyle | aStyle background: self hoveredButtonColor darker ])
]

{ #category : 'building' }
GtLWorldMarking >> newButtonShaped: aButton [
	"The settings the work session button and its dropdown handle share."

	^ aButton
		layout: BlLinearLayout horizontal;
		fitContent;
		geometry: (BlRoundedRectangleGeometry cornerRadius: 4);
		background: self buttonColor;
		padding: self buttonPadding;
		label: self buttonLabelText;
		yourself
]

{ #category : 'building' }
GtLWorldMarking >> newInfoPane [
	"The Title row says what the button says, which follows a rename."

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
	(info rowsWithTitle: (label ifNil: [ info title ]))
		do: [ :each | aPane addChild: (self newInfoRow: each) ].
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
				hExact: 150;
				text: anAssociation key);
		addChild: (BrLabel new
				id: (#gtlWorkSessionInfo , anAssociation key asCamelCase) asSymbol;
				aptitude: BrGlamorousLabelAptitude;
				text: anAssociation value asString);
		yourself
]

{ #category : 'building' }
GtLWorldMarking >> newWorkSessionButton [
	"The work session button at the right end of the world's toolbar: the title on the darkened marker colour; a click opens what the image knows about its work session, with its actions."

	^ (self
		newButtonShaped: (BrButton new
				id: #gtlWorkSessionButton;
				aptitude: self newButtonLabelAptitude
						+ (BrGlamorousWithExplicitTooltipAptitude
								content: [ BrLabel new
										aptitude: BrGlamorousLabelAptitude new;
										padding: (BlInsets all: 5);
										text: self buttonTooltipText ])
						+ (BrGlamorousWithExplicitDropdownAptitude
								handle: [ self newButtonHandle ]
								content: [ self newInfoPane ])))
		constraintsDo: [ :c | c linear vertical alignCenter ];
		margin: (BlInsets left: 4 right: 4);
		yourself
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
GtLWorldMarking >> removeEarlierLabelIn: aSpace [
	(aSpace root query // #gtlWorkSessionLabel) all
		do: [ :each | each removeFromParent ]
]

{ #category : 'marking' }
GtLWorldMarking >> showButtonIn: aWorldElement [
	"aWorldElement keeps me, and its toolbar is built again with my button (GtWorldElement>>#gtLWorkSessionButtonActionFor:)."

	aWorldElement userData at: self class worldElementKey put: self.
	aWorldElement requestToolbarUpdate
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
	"aTitle is what the work session button says and the window title starts with: the work session's title, else its id. The button's colour comes from the appearance the descriptor has now, so a marking again after the work session's colour changed changes the button too."

	title := info
			ifNil: [ 'GT — ' , aTitle ]
			ifNotNil: [ :anInfo | anInfo windowTitleFor: aTitle ].
	label := aTitle.
	tint := aColor.
	info
		ifNotNil: [ :anInfo | 
			anInfo currentDescriptor appearance
				ifNotNil: [ :anAppearance | buttonColor := anAppearance buttonColor ] ]
]
