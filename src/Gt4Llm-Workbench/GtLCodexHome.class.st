"
I am a Codex home (CODEX_HOME) as the workbench reads it: the rollout of a conversation id in sessions/YYYY/MM/DD/rollout-<time>-<id>.jsonl, and the session a run started in an agent folder, found by its session_meta when no hook record gave its id. I read only file names and first records, through gt4llm's GtLACPCodexSessionStore, which also lists the conversations of the home (GtLCodexHomeConversations).
"
Class {
	#name : 'GtLCodexHome',
	#superclass : 'Object',
	#instVars : [
		'directory'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'defaults' }
GtLCodexHome class >> clockMargin [
	"How much earlier than the launch a session may say it started: the clocks of the manager and of Codex are not one."

	^ 10 seconds
]

{ #category : 'instance creation' }
GtLCodexHome class >> on: aDirectory [
	^ self new setDirectory: aDirectory
]

{ #category : 'reading' }
GtLCodexHome >> cachedModelNames [
	"The models Codex lists in models_cache.json (the slug of each), as suggestions: none without the file, or when it does not read as the cache Codex writes."

	| aFile aCache |
	aFile := directory / 'models_cache.json'.
	aFile isFile ifFalse: [ ^ #() ].
	aCache := [ STONJSON fromString: aFile contents ]
			on: STONReaderError
			do: [ :anError | ^ #() ].
	aCache isDictionary ifFalse: [ ^ #() ].
	^ ((aCache at: 'models' ifAbsent: [ #() ])
		select: [ :each | each isDictionary ]
		thenCollect: [ :each | each at: 'slug' ifAbsent: [ each at: 'id' ifAbsent: [ nil ] ] ])
		select: [ :each | each isString and: [ each notEmpty ] ]
]

{ #category : 'reading' }
GtLCodexHome >> dayFoldersFrom: aStart to: anEnd [
	"Codex files a session under the local date it started, in its own zone; the day before the start and the day after the end are looked at too, for a clock or a time zone that differs (the image keeps the zone it started with), and at most the last week."

	| aDate aLastDate theFolders |
	aLastDate := anEnd asLocal asDate next.
	aDate := aStart asLocal asDate previous.
	(aLastDate subtractDate: aDate) > 7 ifTrue: [ aDate := aLastDate addDays: -7 ].
	theFolders := OrderedCollection new.
	[ aDate <= aLastDate ]
		whileTrue: [ theFolders
				add: directory / 'sessions' / (aDate year printPaddedWith: $0 to: 4)
						/ (aDate monthIndex printPaddedWith: $0 to: 2)
						/ (aDate dayOfMonth printPaddedWith: $0 to: 2).
			aDate := aDate next ].
	^ theFolders
]

{ #category : 'accessing' }
GtLCodexHome >> directory [
	^ directory
]

{ #category : 'printing' }
GtLCodexHome >> printOn: aStream [
	aStream
		nextPutAll: 'Codex home ';
		nextPutAll: directory fullName
]

{ #category : 'reading' }
GtLCodexHome >> readRollout: aFile into: aStore [
	"Older gt4llm stores take a rollout into their sessions with readRollout:; newer ones (GT 1.1.84) hand its session_meta record to a block (readRollout:do:) and leave adding it to the caller. A manager may run on either."

	(aStore respondsTo: #readRollout:do:) ifFalse: [ ^ aStore readRollout: aFile ].
	aStore
		readRollout: aFile
		do: [ :aRecord | (aStore sessionAt: aRecord sessionId) addRecord: aRecord ]
]

{ #category : 'reading' }
GtLCodexHome >> rolloutFilesIn: aFolder [
	aFolder isDirectory ifFalse: [ ^ #() ].
	^ aFolder allChildren
		select: [ :each | 
			(each basename beginsWith: 'rollout-')
				and: [ (each basename endsWith: '.jsonl') and: [ each isFile ] ] ]
]

{ #category : 'reading' }
GtLCodexHome >> rolloutOf: anId [
	"The rollout of the conversation, or nil; of several files (an older copy) the latest, by the time in its name."

	^ self rolloutOf: anId in: (self rolloutFilesIn: directory / 'sessions')
]

{ #category : 'reading' }
GtLCodexHome >> rolloutOf: anId in: theFiles [
	| theRollouts |
	(anId isNil or: [ anId isEmpty ]) ifTrue: [ ^ nil ].
	theRollouts := theFiles
			select: [ :each | each basename endsWith: '-' , anId , '.jsonl' ].
	^ theRollouts
		ifEmpty: [ nil ]
		ifNotEmpty: [ (theRollouts asSortedCollection: [ :a :b | a basename >= b basename ]) first ]
]

{ #category : 'reading' }
GtLCodexHome >> rolloutOf: anId since: aDateAndTime until: aNow [
	"The rollout of the conversation among those filed since aDateAndTime (dayFoldersFrom:to:), or nil: a conversation that waits for the rollout of a session it started looks only there, not through the whole home at every read."

	^ self
		rolloutOf: anId
		in: ((self dayFoldersFrom: aDateAndTime to: aNow)
				flatCollect: [ :each | self rolloutFilesIn: each ])
]

{ #category : 'reading' }
GtLCodexHome >> sessionStartedIn: aFolder since: aDateAndTime until: aNow excluding: aBlock [
	"The oldest top-level session whose session_meta names aFolder as its cwd and that started at aDateAndTime or later (with the clock margin), of an id aBlock does not exclude; nil while there is none. The oldest, so that two runs in one shared folder never take each other's ids: a later run's session started after this one's. Only rollouts changed since then are opened, each up to its session_meta (readRollout:into:)."

	| aStore aSince theSessions |
	aSince := aDateAndTime - self class clockMargin.
	aStore := GtLACPCodexSessionStore on: directory.
	(self dayFoldersFrom: aSince to: aNow)
		do: [ :aDayFolder | 
			(self rolloutFilesIn: aDayFolder)
				do: [ :each | each modificationTime >= aSince ifTrue: [ self readRollout: each into: aStore ] ] ].
	theSessions := aStore sessions
			select: [ :each | 
				each createdAt notNil
					and: [ each createdAt >= aSince
							and: [ (each directory ifNotNil: [ :aDirectory | aDirectory fullName ])
									= aFolder fullName and: [ (aBlock value: each sessionId) not ] ] ] ].
	^ theSessions
		ifEmpty: [ nil ]
		ifNotEmpty: [ (theSessions asSortedCollection: [ :a :b | a createdAt <= b createdAt ]) first ]
]

{ #category : 'accessing' }
GtLCodexHome >> sessionStore [
	"gt4llm's store of the home's sessions, read: ids, titles, folders, update times."

	^ (GtLACPCodexSessionStore on: directory) read
]

{ #category : 'initialization' }
GtLCodexHome >> setDirectory: aDirectory [
	directory := aDirectory
]
