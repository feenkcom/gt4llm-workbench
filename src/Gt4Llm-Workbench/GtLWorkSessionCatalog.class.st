"
I am the list of the work sessions of a workbench, made by scanning the descriptors (`session.json`) of the folders under the root's `sessions/`.

A scan ({{gtMethod:GtLWorkSessionCatalog>>#scan}}, at activation and at each refresh of the workbench) keeps the list in step with the disk:
- rows are keyed by their folder: a copied or renamed folder is its own row, with a problem, never merged into the row of the folder it came from; a folder that went away takes its row with it, unless an operation of the row runs;
- every descriptor is read on its own: one that cannot be read is a problem row of its folder, never an empty list, and one of a newer format is read-only;
- a known row is read again only when its `session.json` changed, and never half applied: a descriptor that does not read leaves the row as it was, with the problem shown.
"
Class {
	#name : 'GtLWorkSessionCatalog',
	#superclass : 'Object',
	#instVars : [
		'workbench',
		'workSessions'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'instance creation' }
GtLWorkSessionCatalog class >> workbench: aWorkbench [
	^ self new setWorkbench: aWorkbench
]

{ #category : 'accessing' }
GtLWorkSessionCatalog >> add: aWorkSession [
	workSessions add: aWorkSession.
	workbench announceWorkSessionsChanged.
	^ aWorkSession
]

{ #category : 'private - scanning' }
GtLWorkSessionCatalog >> addRowReadFrom: aDirectory stamp: aStamp [
	| aWorkSession |
	aWorkSession := self readRowAt: aDirectory.
	aWorkSession descriptorFile stamp: aStamp.
	workSessions add: aWorkSession
]

{ #category : 'views' }
GtLWorkSessionCatalog >> gtWorkSessionsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Work sessions';
		priority: 5;
		question: 'Which work sessions did the scan of the root''s sessions folder find, under which folder?';
		items: [ self workSessions asArray ];
		column: 'Work session' text: [ :each | each title ];
		column: 'Folder' text: [ :each | each directory basename ]
]

{ #category : 'printing' }
GtLWorkSessionCatalog >> printOn: aStream [
	aStream
		nextPutAll: 'catalog of ';
		print: workSessions size;
		nextPutAll: ' work sessions'
]

{ #category : 'private - scanning' }
GtLWorkSessionCatalog >> readRowAt: aDirectory [
	"An unreadable descriptor makes a problem row of its folder."

	^ [ GtLWorkSession
		fromDescriptor: (GtLWorkSessionDescriptor readFromDirectory: aDirectory)
		in: workbench ]
		on: Error
		do: [ :anError | 
			GtLWorkSession
				problemRowIn: workbench
				directory: aDirectory
				problem: 'session.json cannot be read: ' , anError messageText ]
]

{ #category : 'private' }
GtLWorkSessionCatalog >> reapply: aDirectory to: aWorkSession stamp: aStamp [
	"A reader never half-applies: a descriptor that does not read or build leaves the row as it was, with the problem shown; a readable one is applied under the row's mutex, which rebuilds its conversations and their transcript readers. Only an operation of this image holds the row back (submissions current): the descriptor another image's operation writes is applied while it runs there."

	| aRead |
	aRead := [ GtLWorkSession
			fromDescriptor: (GtLWorkSessionDescriptor readFromDirectory: aDirectory)
			in: workbench ]
			on: Error
			do: [ :anError | 
				^ aWorkSession
					descriptorTurnedUnreadable: 'session.json cannot be read: ' , anError messageText ].
	aWorkSession problems forgetDescriptorReadProblem
		ifTrue: [ aWorkSession announceAspect: #status ].
	aWorkSession
		critical: [ aWorkSession submissions current
				ifNil: [ aWorkSession applyDescriptor: aRead descriptorFile descriptor.
					aWorkSession descriptorFile stamp: aStamp ] ]
		ifLocked: [  ]
]

{ #category : 'accessing' }
GtLWorkSessionCatalog >> remove: aWorkSession [
	workSessions remove: aWorkSession ifAbsent: [ nil ].
	workbench announceWorkSessionsChanged
]

{ #category : 'scanning' }
GtLWorkSessionCatalog >> removeRowsWithout: theDirectories [
	"A folder removed or renamed outside the workbench image takes its row with it; a row whose operation runs (a create before its folder exists) stays."

	workSessions
		removeAllSuchThat: [ :each | each isBusy not and: [ (theDirectories includes: each directory) not ] ]
]

{ #category : 'private - scanning' }
GtLWorkSessionCatalog >> rescan: anExisting at: aDirectory stamp: aStamp [
	"A known row is re-applied only when its session.json changed since it was last read or written."

	(aStamp notNil and: [ anExisting descriptorFile stamp = aStamp ])
		ifTrue: [ ^ self ].
	self
		reapply: aDirectory
		to: anExisting
		stamp: aStamp
]

{ #category : 'accessing' }
GtLWorkSessionCatalog >> rowAt: aDirectory [
	^ workSessions detect: [ :each | each directory = aDirectory ] ifNone: [ nil ]
]

{ #category : 'scanning' }
GtLWorkSessionCatalog >> scan [
	| theDirectories |
	theDirectories := workbench layout sessionsDirectory exists
			ifTrue: [ workbench layout sessionsDirectory directories
					select: [ :each | workbench layout isSessionDirectory: each ] ]
			ifFalse: [ #() ].
	theDirectories do: [ :each | self scanDirectory: each ].
	self removeRowsWithout: theDirectories.
	workbench announceWorkSessionsChanged.
	^ workSessions copy
]

{ #category : 'scanning' }
GtLWorkSessionCatalog >> scanDirectory: aDirectory [
	"Rows are keyed by their folder: a copied or renamed folder is its own row, never merged into the row of the folder it came from."

	| aStamp |
	aStamp := GtLWorkSessionDescriptorFile stampIn: aDirectory.
	(self rowAt: aDirectory)
		ifNotNil: [ :anExisting | 
			^ self
				rescan: anExisting
				at: aDirectory
				stamp: aStamp ].
	self addRowReadFrom: aDirectory stamp: aStamp
]

{ #category : 'initialization' }
GtLWorkSessionCatalog >> setWorkbench: aWorkbench [
	workbench := aWorkbench.
	workSessions := OrderedCollection new
]

{ #category : 'accessing' }
GtLWorkSessionCatalog >> workSessions [
	^ workSessions copy
]
