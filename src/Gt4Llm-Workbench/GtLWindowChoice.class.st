"
I am one choice of the Window setting of a work session: A GT window, No window (open one later) or Headless (never a window), with my label, my caption and my summary in the form and the VM mode and initial worlds I persist. My class side is a closed catalogue (all, named:, closestTo:), not a registry of GtLFormChoices: I stand for the two spec fields vmMode and initialWorlds, which no client extends. The form, the request, the launch tool, Start with a GT window and the ACP launch mode ask me, so a wording or a new choice changes in one place.
"
Class {
	#name : 'GtLWindowChoice',
	#superclass : 'Object',
	#instVars : [
		'key',
		'label',
		'summary',
		'caption',
		'vmMode',
		'initialWorlds'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'catalogue' }
GtLWindowChoice class >> all [
	^ {self gtWindow.
		self windowLater.
		self headless}
]

{ #category : 'catalogue' }
GtLWindowChoice class >> closestTo: aSpec [
	"The choice of aSpec's VM mode and initial worlds; the older Headless with One marked world shows no window, so it is Headless."

	^ self all
		detect: [ :each | each vmMode = aSpec vmMode and: [ each initialWorlds = aSpec initialWorlds ] ]
		ifNone: [ self headless ]
]

{ #category : 'catalogue' }
GtLWindowChoice class >> formChoices [
	^ self all collect: [ :each | each key -> each label ]
]

{ #category : 'catalogue' }
GtLWindowChoice class >> gtWindow [
	^ self
		key: #gtWindow
		label: 'A GT window'
		summary: 'GT window'
		caption: 'The image opens one GT window, marked with the session''s title and colour.'
		vmMode: #interactive
		initialWorlds: #oneMarkedWorld
]

{ #category : 'catalogue' }
GtLWindowChoice class >> headless [
	^ self
		key: #headless
		label: 'Headless (never a window)'
		summary: 'headless'
		caption: 'The image never shows a window; Start with a GT window starts it again with one.'
		vmMode: #headless
		initialWorlds: #none
]

{ #category : 'instance creation' }
GtLWindowChoice class >> key: aKey label: aLabel summary: aSummary caption: aCaption vmMode: aVmMode initialWorlds: theInitialWorlds [
	^ self new
		setKey: aKey
		label: aLabel
		summary: aSummary
		caption: aCaption
		vmMode: aVmMode
		initialWorlds: theInitialWorlds
]

{ #category : 'catalogue' }
GtLWindowChoice class >> named: aKey [
	^ self all
		detect: [ :each | each key = aKey asSymbol ]
		ifNone: [ self
				error: 'no window choice ' , aKey printString , ': gtWindow, windowLater or headless' ]
]

{ #category : 'catalogue' }
GtLWindowChoice class >> windowLater [
	^ self
		key: #windowLater
		label: 'No window (open one later)'
		summary: 'no window yet (Open a GT window later)'
		caption: 'The image runs a GT VM without a window; Open a GT window opens one when you need it.'
		vmMode: #interactive
		initialWorlds: #none
]

{ #category : 'comparing' }
GtLWindowChoice >> = anObject [
	^ self class = anObject class and: [ key = anObject key ]
]

{ #category : 'applying' }
GtLWindowChoice >> applyTo: aSpecOrRequest [
	aSpecOrRequest
		vmMode: vmMode;
		initialWorlds: initialWorlds
]

{ #category : 'testing' }
GtLWindowChoice >> canOpenAWindowLater [
	^ vmMode = #interactive
]

{ #category : 'accessing' }
GtLWindowChoice >> caption [
	^ caption
]

{ #category : 'views' }
GtLWindowChoice >> gtSettingsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Settings';
		priority: 10;
		question: 'What does this window choice persist, and does the image show a window at start?';
		items: [ {'VM mode' -> vmMode.
				'Initial worlds' -> initialWorlds.
				'A window at start' -> self opensAWorldAtStart.
				'Open a GT window later' -> self canOpenAWindowLater.
				'Caption' -> caption} ];
		column: 'Setting'
			text: [ :each | each key ]
			width: 160;
		column: 'Value' text: [ :each | each value printString ]
]

{ #category : 'comparing' }
GtLWindowChoice >> hash [
	^ key hash
]

{ #category : 'accessing' }
GtLWindowChoice >> initialWorlds [
	^ initialWorlds
]

{ #category : 'accessing' }
GtLWindowChoice >> key [
	^ key
]

{ #category : 'accessing' }
GtLWindowChoice >> label [
	^ label
]

{ #category : 'testing' }
GtLWindowChoice >> opensAWorldAtStart [
	^ vmMode = #interactive and: [ initialWorlds ~= #none ]
]

{ #category : 'printing' }
GtLWindowChoice >> printOn: aStream [
	aStream nextPutAll: label
]

{ #category : 'initialization' }
GtLWindowChoice >> setKey: aKey label: aLabel summary: aSummary caption: aCaption vmMode: aVmMode initialWorlds: theInitialWorlds [
	key := aKey.
	label := aLabel.
	summary := aSummary.
	caption := aCaption.
	vmMode := aVmMode.
	initialWorlds := theInitialWorlds
]

{ #category : 'accessing' }
GtLWindowChoice >> summary [
	"How the image summary of the form names me."

	^ summary
]

{ #category : 'accessing' }
GtLWindowChoice >> vmMode [
	^ vmMode
]
