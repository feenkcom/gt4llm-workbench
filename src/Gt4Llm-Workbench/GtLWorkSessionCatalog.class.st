"
I build the list of work sessions by scanning descriptors under sessions/. Rows are keyed by their folder: a copied or renamed folder is its own row, a folder that went away takes its row with it (unless an operation of the row runs). Every descriptor is read in isolation: an unreadable one, one of a newer format or one that names another folder becomes a problem row, never an empty list.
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
	workbench announceSessionsChanged.
	^ aWorkSession
]

{ #category : 'private - scanning' }
GtLWorkSessionCatalog >> addRowReadFrom: aDirectory stamp: aStamp [
	| aWorkSession |
	aWorkSession := self readRowAt: aDirectory.
	aWorkSession descriptorStamp: aStamp.
	workSessions add: aWorkSession.
	aWorkSession migrateDescriptorIfNeeded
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
	"A reader never half-applies: a descriptor that does not read or build leaves the row as it was, with the problem shown; a readable one is applied under the row's mutex, which rebuilds its conversations and their transcript readers."

	| aRead |
	aRead := [ GtLWorkSession
			fromDescriptor: (GtLWorkSessionDescriptor readFromDirectory: aDirectory)
			in: workbench ]
			on: Error
			do: [ :anError | 
				^ aWorkSession
					descriptorTurnedUnreadable: 'session.json cannot be read: ' , anError messageText ].
	aWorkSession forgetDescriptorReadProblem.
	aWorkSession
		critical: [ aWorkSession isBusy
				ifFalse: [ aWorkSession applyDescriptor: aRead descriptor.
					aWorkSession descriptorStamp: aStamp ] ]
		ifLocked: [  ]
]

{ #category : 'accessing' }
GtLWorkSessionCatalog >> remove: aWorkSession [
	workSessions remove: aWorkSession ifAbsent: [ nil ].
	workbench announceSessionsChanged
]

{ #category : 'scanning' }
GtLWorkSessionCatalog >> removeRowsWithout: theDirectories [
	"A folder removed or renamed outside the manager takes its row with it; a row whose operation runs (a create before its folder exists) stays."

	workSessions
		removeAllSuchThat: [ :each | each isBusy not and: [ (theDirectories includes: each directory) not ] ]
]

{ #category : 'private - scanning' }
GtLWorkSessionCatalog >> rescan: anExisting at: aDirectory stamp: aStamp [
	"A known row is re-applied only when its session.json changed since it was last read or written."

	(aStamp notNil and: [ anExisting descriptorStamp = aStamp ]) ifTrue: [ ^ self ].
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
	workbench announceSessionsChanged.
	^ workSessions copy
]

{ #category : 'scanning' }
GtLWorkSessionCatalog >> scanDirectory: aDirectory [
	"Rows are keyed by their folder: a copied or renamed folder is its own row, never merged into the row of the folder it came from."

	| aStamp |
	aStamp := GtLWorkSession descriptorStampIn: aDirectory.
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
