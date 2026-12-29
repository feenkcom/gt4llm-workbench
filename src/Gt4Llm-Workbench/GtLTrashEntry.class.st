"
I am one folder under the root's `trash/`, with the marker that says how to finish it.

The marker lets a Delete or a Refresh of the image that stopped half way be finished later, instead of leaving half a folder.

Before a Delete moves a session folder to the trash, or a Refresh moves the old image there, its step writes my marker, `trash-entry.json`: the kind, the lease holder and VM session that moved the folder, whether the agent folder goes too (Delete), and whether the Refresh passed its commit point. When the operation ends, a marker still there is marked interrupted.

The lease holder's trash sweep ({{gtMethod:GtLWorkbench>>#sweepTrash}}, at activation and in the monitor) finishes every entry that no running operation still moves ({{gtMethod:GtLTrashEntry>>#finishIn:}}): a session folder by the finish steps of its deletion ({{gtClass:GtLWorkSessionDeletion}}), from the descriptor that moved with it; a Refresh by rolling it back or forward; anything else by deleting it. A marker of a newer format is left to the workbench image that wrote it.
"
Class {
	#name : 'GtLTrashEntry',
	#superclass : 'Object',
	#instVars : [
		'directory',
		'host'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'accessing' }
GtLTrashEntry class >> jsonFormat [
	"The marker Delete and Refresh write before they move a folder to trash; a later workbench image's sweep reads it. A marker of a newer format is left to the workbench image that wrote it."

	<gtLJsonFormat: #durable>
	^ GtLFileFormat named: self markerName version: 1
]

{ #category : 'accessing' }
GtLTrashEntry class >> markerName [
	^ 'trash-entry.json'
]

{ #category : 'instance creation' }
GtLTrashEntry class >> on: aDirectory host: aHost [
	"aHost makes my changes: the marker, the moves and the deletes."

	^ self new setDirectory: aDirectory host: aHost
]

{ #category : 'accessing' }
GtLTrashEntry >> directory [
	^ directory
]

{ #category : 'actions' }
GtLTrashEntry >> finishIn: aWorkbench [
	self newerMarkerProblem ifNotNil: [ :aProblem | ^ self error: aProblem ].
	self isRefresh
		ifTrue: [ ^ self isCommitted ifTrue: [ self rollForward ] ifFalse: [ self rollBack ] ].
	(directory / GtLWorkSessionDescriptor fileName) exists
		ifFalse: [ aWorkbench beaconLog keepFilesInFolder: directory named: directory basename.
			^ (host deleteTree: directory) count printString , ' entries deleted' ].
	^ (GtLWorkSessionDeletion
		workSession: (GtLWorkSession
				fromDescriptor: (GtLWorkSessionDescriptor readFromDirectory: directory)
				in: aWorkbench)
		withAgentFolder: (self markerContents
				at: 'withAgentFolder'
				ifAbsent: [ false ]) = true) finishFrom: directory
]

{ #category : 'views' }
GtLTrashEntry >> gtEntryFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Trash entry';
		priority: 5;
		question: 'Which folder is in the trash, how far did its move get, and what does finishing it keep or delete?';
		items: [ {'Folder' -> directory.
				'Phase' -> self phase.
				'Committed (finished forward)' -> self isCommitted.
				'Of a Refresh (else a Delete)' -> self isRefresh.
				'Kept paths' -> self keptPaths.
				'Marker' -> self markerContents} ];
		column: 'Fact'
			text: [ :each | each key ]
			width: 200;
		column: 'Value' text: [ :each | GtLViewText of: each value ];
		send: [ :each | each value ]
]

{ #category : 'testing' }
GtLTrashEntry >> isCommitted [
	^ (self markerContents at: 'phase' ifAbsent: [ nil ]) = 'after-commit'
]

{ #category : 'testing' }
GtLTrashEntry >> isMovedBy: aWorkbench [
	"An operation still moves me: one of aWorkbench in this run of its image (an earlier run of the same workbench image has ended: its VM session differs), or one of another holder that holds a live lease. The sweep leaves me to it. A marker without a VM session is taken for this run, as before."

	| aContents aHolder |
	aContents := self markerContents.
	(aContents at: 'state' ifAbsent: [ nil ]) = 'running' ifFalse: [ ^ false ].
	(aContents at: 'holderId' ifAbsent: [ nil ]) = aWorkbench lease holderId
		ifTrue: [ ^ (aContents at: 'vmSessionId' ifAbsent: [ aWorkbench lease vmSessionId ])
				= aWorkbench lease vmSessionId ].
	aHolder := aWorkbench lease currentHolder ifNil: [ ^ false ].
	^ (aHolder at: 'holderId' ifAbsent: [ nil ])
		= (aContents at: 'holderId' ifAbsent: [ nil ])
		and: [ (aWorkbench lease isStale: aHolder) not ]
]

{ #category : 'testing' }
GtLTrashEntry >> isNamedByTheDescriptorIn: aSessionDirectory [
	| aDictionary |
	(aSessionDirectory notNil
		and: [ (aSessionDirectory / GtLWorkSessionDescriptor fileName) exists ])
		ifFalse: [ ^ false ].
	aDictionary := [ GtLCanonicalJson
			readFile: aSessionDirectory / GtLWorkSessionDescriptor fileName ]
			on: Error
			do: [ :anError | ^ true ].
	^ ((aDictionary at: 'installation' ifAbsent: [ nil ])
		ifNotNil: [ :anInstallation | 
			anInstallation isDictionary
				ifTrue: [ anInstallation at: 'path' ifAbsent: [ nil ] ]
				ifFalse: [ nil ] ]) = directory fullName
]

{ #category : 'testing' }
GtLTrashEntry >> isRefresh [
	^ (self markerContents at: 'kind' ifAbsent: [ nil ]) = 'refresh'
]

{ #category : 'accessing' }
GtLTrashEntry >> keptPaths [
	^ self markerContents at: 'kept' ifAbsent: [ #() ]
]

{ #category : 'accessing' }
GtLTrashEntry >> markCommitted [
	| aContents |
	directory exists ifFalse: [ ^ self ].
	aContents := self markerContents.
	aContents at: 'phase' put: 'after-commit'.
	self writeMarker: aContents
]

{ #category : 'marking' }
GtLTrashEntry >> markFor: aWorkbench withAgentFolder: aBoolean [
	self
		writeMarker: (OrderedDictionary new
				at: 'kind' put: 'delete';
				at: 'holderId' put: aWorkbench lease holderId;
				at: 'vmSessionId' put: aWorkbench lease vmSessionId;
				at: 'withAgentFolder' put: aBoolean;
				at: 'state' put: 'running';
				yourself)
]

{ #category : 'marking' }
GtLTrashEntry >> markInterrupted [
	| aContents |
	directory exists ifFalse: [ ^ self ].
	aContents := self markerContents.
	aContents at: 'state' put: 'interrupted'.
	self writeMarker: aContents
]

{ #category : 'accessing' }
GtLTrashEntry >> markRefreshFor: aWorkbench sessionDirectory: aDirectory kept: thePaths [
	"A refresh moves an old image here before its commit point, the descriptor write that names the new image: the phase tells the sweep to roll back or forward."

	self
		writeMarker: (OrderedDictionary new
				at: 'kind' put: 'refresh';
				at: 'holderId' put: aWorkbench lease holderId;
				at: 'vmSessionId' put: aWorkbench lease vmSessionId;
				at: 'state' put: 'running';
				at: 'phase' put: 'before-commit';
				at: 'sessionDirectory' put: aDirectory fullName;
				at: 'kept' put: thePaths asArray;
				yourself)
]

{ #category : 'accessing' }
GtLTrashEntry >> marker [
	^ directory / self class markerName
]

{ #category : 'accessing' }
GtLTrashEntry >> markerContents [
	"A missing or unreadable marker: an entry nobody is moving, finished as a delete without its agent folder."

	self marker exists ifFalse: [ ^ OrderedDictionary new ].
	^ [ GtLCanonicalJson readFile: self marker ]
		on: Error
		do: [ :anError | OrderedDictionary new ]
]

{ #category : 'private' }
GtLTrashEntry >> move: aReference to: aTarget [
	"Only what is at aReference and not yet at aTarget moves."

	((aReference exists or: [ aReference isSymlink ])
		and: [ (aTarget exists or: [ aTarget isSymlink ]) not ]) ifFalse: [ ^ self ].
	host ensureFolder: aTarget parent.
	host rename: aReference to: aTarget
]

{ #category : 'accessing' }
GtLTrashEntry >> newerMarkerProblem [
	"Why the sweep leaves me, or nil: a marker of a newer format, whose entry this code may not know how to finish."

	^ (self class jsonFormat read: self markerContents) readOnlyProblem
]

{ #category : 'accessing' }
GtLTrashEntry >> phase [
	^ self markerContents at: 'phase' ifAbsent: [ nil ]
]

{ #category : 'printing' }
GtLTrashEntry >> printOn: aStream [
	aStream
		nextPutAll: 'Trash entry ';
		nextPutAll: directory basename
]

{ #category : 'actions' }
GtLTrashEntry >> rollBack [
	"Before the commit the descriptor still names the old image: it goes back to its place with the kept parts, and the new image is dropped."

	| aSession anImage aNew |
	aSession := self sessionDirectory.
	(aSession notNil and: [ aSession exists ])
		ifFalse: [ ^ self error: 'the session folder of this refresh is gone' ].
	anImage := aSession / 'image'.
	aNew := aSession / 'image.new'.
	(anImage exists and: [ aNew exists not ])
		ifTrue: [ host rename: anImage to: aNew ].
	anImage exists
		ifTrue: [ ^ self error: 'both image and image.new exist: the old image is left in trash' ].
	aNew exists
		ifTrue: [ self keptPaths
				do: [ :each | self move: (aNew resolveString: each) to: (directory resolveString: each) ] ].
	self unmark.
	host rename: directory to: anImage.
	^ 'refresh rolled back: the old image is back in ' , anImage fullName , ', '
		, (host deleteTree: aNew) count printString , ' entries of image.new deleted'
]

{ #category : 'actions' }
GtLTrashEntry >> rollForward [
	"After the commit the descriptor names the new image: kept parts still here move into it; the rest is deleted, never a part the kept list covers or a folder a descriptor names."

	| aSession anImage theLeft |
	aSession := self sessionDirectory.
	anImage := aSession ifNotNil: [ aSession / 'image' ].
	(anImage notNil and: [ anImage exists ])
		ifTrue: [ self keptPaths
				do: [ :each | self move: (directory resolveString: each) to: (anImage resolveString: each) ] ].
	theLeft := self keptPaths
			select: [ :each | 
				| aKept |
				aKept := directory resolveString: each.
				aKept exists or: [ aKept isSymlink ] ].
	theLeft
		ifNotEmpty: [ ^ self error: 'kept parts are still here: ' , (', ' join: theLeft) ].
	(self isNamedByTheDescriptorIn: aSession)
		ifTrue: [ ^ self error: 'the descriptor names this folder' ].
	^ 'refresh finished: ' , (host deleteTree: directory) count printString
		, ' entries of the old image deleted'
]

{ #category : 'accessing' }
GtLTrashEntry >> sessionDirectory [
	^ directory fileSystem
		referenceTo: (self markerContents at: 'sessionDirectory' ifAbsent: [ ^ nil ])
]

{ #category : 'initialization' }
GtLTrashEntry >> setDirectory: aDirectory host: aHost [
	directory := aDirectory.
	host := aHost
]

{ #category : 'marking' }
GtLTrashEntry >> unmark [
	host deleteTree: self marker
]

{ #category : 'private' }
GtLTrashEntry >> writeMarker: aDictionary [
	"Through my format (GtLJsonFile>>#contentsToWrite:), as the marker reads now: the version first, and a marker of a newer format is never written over."

	^ host
		writeJson: ((GtLJsonFile on: self marker format: self class jsonFormat)
				reading: (self class jsonFormat read: self markerContents);
				contentsToWrite: aDictionary)
		to: self marker
]
