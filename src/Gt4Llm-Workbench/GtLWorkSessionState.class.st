"
I am one state of a work session, one row of the state table, such as Running, Stopped or Not responding.

The states are: Unknown; Busy; Deleted (a Delete passed its commit point: nothing is allowed any more); Descriptor problem; Starting; Startup failed; Not responding; Running; Running (adopted); Incomplete; Conflict (a process the workbench does not know holds one of its ports); ""Image down, agent alive""; Stopped.

The table is data ({{gtMethod:GtLWorkSessionState class>>#all}}, my State table view): each state has a key that scripts and waits use (#running, #stopped, …), a label and a colour. I am the part of a work session's status ({{gtClass:GtLWorkSessionStatus}}) that decides which operations are allowed, but the operations are not mine: the operation registry ({{gtClass:GtLOperationRegistry}}) says which kinds each state allows, so the table, the gates and the toolbar cannot disagree. A state is compared with a key through the status ({{gtMethod:GtLWorkSessionStatus>>#isInState:}}): I do not equal my key.
"
Class {
	#name : 'GtLWorkSessionState',
	#superclass : 'Object',
	#instVars : [
		'key',
		'label',
		'color'
	],
	#category : 'Gt4Llm-Workbench-Status',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Status'
}

{ #category : 'states' }
GtLWorkSessionState class >> adopted [
	^ self
		key: #adopted
		label: 'Running (adopted)'
		color: (Color fromHexString: '14A8B8')
]

{ #category : 'accessing' }
GtLWorkSessionState class >> all [
	"In the order the status derives them: the rows with a live image identity come before Incomplete."

	^ {self unknown.
		self busy.
		self deleted.
		self descriptorProblem.
		self starting.
		self startupFailed.
		self unresponsive.
		self running.
		self adopted.
		self incomplete.
		self conflict.
		self imageDownAgentAlive.
		self stopped}
]

{ #category : 'states' }
GtLWorkSessionState class >> busy [
	^ self
		key: #busy
		label: 'Busy'
		color: (Color fromHexString: '3B82F6')
]

{ #category : 'states' }
GtLWorkSessionState class >> conflict [
	^ self
		key: #conflict
		label: 'Conflict'
		color: (Color fromHexString: 'E04848')
]

{ #category : 'states' }
GtLWorkSessionState class >> deleted [
	"A work session whose Delete passed its commit point: nothing brings it back, and no operation is allowed."

	^ self
		key: #deleted
		label: 'Deleted'
		color: (Color fromHexString: '998877')
]

{ #category : 'states' }
GtLWorkSessionState class >> descriptorProblem [
	^ self
		key: #descriptorProblem
		label: 'Descriptor problem'
		color: (Color fromHexString: 'E04848')
]

{ #category : 'gt-extensions' }
GtLWorkSessionState class >> gtStateTableFor: aView [
	<gtClassView>
	| aRegistry |
	aRegistry := GtLOperationRegistry default.
	^ aView columnedList
		title: 'State table';
		priority: 5;
		question: 'Which states can a work session be in, and which registered operations does each allow before their conditions?';
		items: [ self all ];
		column: 'State'
			text: [ :each | each label asRopedText foreground: each color ]
			width: 180;
		column: 'Allowed operations'
			text: [ :each | ' ' join: (each allowedOperationsIn: aRegistry) ]
]

{ #category : 'states' }
GtLWorkSessionState class >> imageDownAgentAlive [
	^ self
		key: #imageDownAgentAlive
		label: 'Image down, agent alive'
		color: (Color fromHexString: 'E04848')
]

{ #category : 'states' }
GtLWorkSessionState class >> incomplete [
	^ self
		key: #incomplete
		label: 'Incomplete'
		color: (Color fromHexString: 'C9A21A')
]

{ #category : 'private' }
GtLWorkSessionState class >> key: aSymbol label: aString color: aColor [
	^ self new
		setKey: aSymbol
		label: aString
		color: aColor
]

{ #category : 'catalogue' }
GtLWorkSessionState class >> keys [
	^ self all collect: [ :each | each key ]
]

{ #category : 'states' }
GtLWorkSessionState class >> running [
	^ self
		key: #running
		label: 'Running'
		color: (Color fromHexString: '22A35A')
]

{ #category : 'states' }
GtLWorkSessionState class >> starting [
	^ self
		key: #starting
		label: 'Starting'
		color: (Color fromHexString: '3B82F6')
]

{ #category : 'states' }
GtLWorkSessionState class >> startupFailed [
	^ self
		key: #startupFailed
		label: 'Startup failed'
		color: (Color fromHexString: 'E04848')
]

{ #category : 'states' }
GtLWorkSessionState class >> stopped [
	^ self
		key: #stopped
		label: 'Stopped'
		color: Color gray
]

{ #category : 'states' }
GtLWorkSessionState class >> unknown [
	^ self
		key: #unknown
		label: 'Unknown'
		color: Color gray
]

{ #category : 'states' }
GtLWorkSessionState class >> unresponsive [
	^ self
		key: #unresponsive
		label: 'Not responding'
		color: (Color fromHexString: 'F08C24')
]

{ #category : 'comparing' }
GtLWorkSessionState >> = anObject [
	^ self class = anObject class and: [ key = anObject key ]
]

{ #category : 'accessing' }
GtLWorkSessionState >> allowedOperationsIn: anOperationRegistry [
	^ ((anOperationRegistry kindsAllowedIn: self) collect: [ :each | each key ])
		asArray
]

{ #category : 'accessing' }
GtLWorkSessionState >> color [
	^ color
]

{ #category : 'testing' }
GtLWorkSessionState >> endsAWait [
	"Without an operation in flight, nothing brings a work session in this state to running or to an agent state."

	^ #(#stopped #incomplete #startupFailed #descriptorProblem #conflict #deleted)
		includes: key
]

{ #category : 'comparing' }
GtLWorkSessionState >> hash [
	^ key hash
]

{ #category : 'testing' }
GtLWorkSessionState >> isRunning [
	^ #(#running #adopted) includes: key
]

{ #category : 'accessing' }
GtLWorkSessionState >> key [
	^ key
]

{ #category : 'accessing' }
GtLWorkSessionState >> label [
	^ label
]

{ #category : 'accessing' }
GtLWorkSessionState >> notWhileText [
	"A refusal in a few words beside a menu item that I refuse: not while <my label>, or the image's condition when my label is long."

	^ {#unresponsive -> 'image not responding'.
		#imageDownAgentAlive -> 'image down'.
		#descriptorProblem -> 'descriptor problem'} asDictionary
		at: key
		ifAbsent: [ 'not while ' , self shortLabel ]
]

{ #category : 'printing' }
GtLWorkSessionState >> printOn: aStream [
	aStream nextPutAll: label
]

{ #category : 'initialization' }
GtLWorkSessionState >> setKey: aSymbol label: aString color: aColor [
	key := aSymbol.
	label := aString.
	color := aColor
]

{ #category : 'accessing' }
GtLWorkSessionState >> shortLabel [
	"My label in a few words, for a refusal beside a menu item (needs …): a long label is shortened."

	^ {#adopted -> 'adopted image'.
		#imageDownAgentAlive -> 'Image down'} asDictionary at: key ifAbsent: [ label ]
]
