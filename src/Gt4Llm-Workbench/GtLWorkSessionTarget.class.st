"
I am a work session as the target of operations: what the runner admits one operation at a time on, with its journal, its facts and its epoch.

The core judges every plan by its target: my epoch (operations admitted or ended since the plan was made make it stale), my fact source ({{gtClass:GtLWorkSessionFactSource}}) and the facts the monitor's probe changed. My journal is `journal.jsonl` in the work session's folder ({{gtMethod:GtLWorkSessionTarget>>#journal}}); Create and Delete, which make or remove that folder, journal in the workbench target's journal instead. {{gtMethod:GtLWorkSessionTarget>>#operations}} answers what ran on me, read back from both journals and read again only after one of their files changed.

A plan made outside the kinds' planners, a repair, runs as an operation of my work session ({{gtMethod:GtLWorkSessionTarget>>#newOperationFor:}}) and is submitted through its queue ({{gtMethod:GtLWorkSessionTarget>>#submit:confirmed:}}), so it passes the same gate. A work session that Create still makes has a target id of its own until Create named it ({{gtMethod:GtLWorkSessionTarget>>#followWorkSessionId}}). I stay in the operation environment, so I am restored after a restart or a new lease holder, while my work session has an id and is not deleted.

The repair rules that depend on the work session are mine: an Undo of a Refresh or Update is refused once a later one swapped in a newer image ({{gtMethod:GtLWorkSessionTarget>>#refusalToUndo:}}), and the image a cut Start launched and the work session holds is handed over rather than owned ({{gtMethod:GtLWorkSessionTarget>>#nameOfHeldProcessStoppedBy:}}).
"
Class {
	#name : 'GtLWorkSessionTarget',
	#superclass : 'GtLImageTarget',
	#instVars : [
		'workSession',
		'readings'
	],
	#classVars : [
		'JournalSwitch'
	],
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'instance creation' }
GtLWorkSessionTarget class >> journalFileWithoutAFolder [
	"The journal of a work session that has no folder yet names a folder that does not exist: it reads nothing and writes nothing."

	^ FileSystem memory / 'no folder yet' / 'journal.jsonl'
]

{ #category : 'accessing' }
GtLWorkSessionTarget class >> journalSwitch [
	"One mutex for the moment a target takes the journal of its new folder."

	^ JournalSwitch ifNil: [ JournalSwitch := Mutex new ]
]

{ #category : 'instance creation' }
GtLWorkSessionTarget class >> workSession: aWorkSession [
	| anEnvironment aTarget |
	anEnvironment := aWorkSession workbench operationEnvironment.
	aTarget := self new
			setWorkSession: aWorkSession;
			imageEndpoint: aWorkSession imageController;
			initializeId: (aWorkSession id
						ifNil: [ 'new-' , (UUID new asString36 first: 8) ])
				environment: anEnvironment
				journal: (aWorkSession workbench
						journalOn: (aWorkSession journalFile ifNil: [ self journalFileWithoutAFolder ]))
				factSource: (GtLWorkSessionFactSource workSession: aWorkSession);
			parentJournal: anEnvironment workbenchTarget journal;
			endHook: [ :anOperation :aTell | aWorkSession operationEnded: anOperation thenDo: aTell ];
			yourself.
	(aWorkSession id notNil and: [ aWorkSession isBeingDeleted not ])
		ifTrue: [ anEnvironment addTarget: aTarget ].
	^ aTarget
]

{ #category : 'accessing' }
GtLWorkSessionTarget >> endHookTimeout [
	"The setting endHookTimeout: the end hook waits for the monitor's next probe."

	^ workSession workbench settings endHookTimeout
]

{ #category : 'renaming' }
GtLWorkSessionTarget >> followWorkSessionId [
	"Once Create named my work session and nothing holds me, I take its id, so the texts and the lines of later operations name it."

	workSession id ifNotNil: [ :anId | anId = id ifFalse: [ self renameTo: anId ] ]

]

{ #category : 'repairing' }
GtLWorkSessionTarget >> hasSwapped: anOperation [
	"Whether anOperation's swap of the new image ran to its end: the swap is the commit point of a kind that replaces the image."

	^ anOperation plan steps
		anySatisfy: [ :each | each isCommitPoint and: [ (anOperation stateOfStep: each) = #done ] ]
]

{ #category : 'accessing' }
GtLWorkSessionTarget >> journal [
	"journal.jsonl in my work session's folder. A work session not named yet has no folder: its journal names a folder that does not exist, so it writes nothing (Create journals in my parent journal), and I take the right one once the folder is known, once: two processes that ask at that moment get one journal (journalSwitch)."

	| aFile |
	aFile := workSession journalFile ifNil: [ ^ journal ].
	journal file = aFile ifTrue: [ ^ journal ].
	^ self class journalSwitch
		critical: [ journal file = aFile
				ifFalse: [ journal := (workSession workbench journalOn: aFile)
							liveness: [ :anOperationId :anImageRecord | self stateOfUnended: anOperationId image: anImageRecord ];
							yourself.
					readings := nil ].
			journal ]
]

{ #category : 'accessing' }
GtLWorkSessionTarget >> knownId [
	"My work session's id once Create named it, while I keep my first id until nothing holds me (followWorkSessionId)."

	^ (workSession ifNotNil: [ :aWorkSession | aWorkSession id ]) ifNil: [ id ]
]

{ #category : 'repairing' }
GtLWorkSessionTarget >> nameOfHeldProcessStoppedBy: anAction [
	"My work session's agent image, when anAction stops it: the work session holds the image it spawned or adopted (the monitor adopts the still living image of a cut Start), so the cut Start no longer owns it, and an Undo that stops it quits it without saving."

	| anIdentity |
	anAction stopsProcessTree ifFalse: [ ^ nil ].
	anIdentity := workSession imageIdentity ifNil: [ ^ nil ].
	(anIdentity pid = anAction pid
		and: [ anIdentity startTime = anAction startTime ]) ifFalse: [ ^ nil ].
	^ 'the agent image of this work session'
]

{ #category : 'operations' }
GtLWorkSessionTarget >> newOperationFor: aPlan [
	"A plan made outside my work session's planners (a repair: Undo, Plan again, Accept as is) runs as an operation of my work session, as every operation on me does."

	^ GtLWorkSessionOperation plan: aPlan workSession: workSession
]

{ #category : 'repairs' }
GtLWorkSessionTarget >> noteOutcomeOf: anOperation [
	"A repair, such as the Undo of a cut Create, may stop the image process that the cut operation owned: once it ended, an image process it stopped is no longer my work session's, so the monitor does not take its end for a crash. An image that ended on its own while another repair ran is still a crash."

	super noteOutcomeOf: anOperation.
	(anOperation isRepair and: [ self stoppedTheImage: anOperation ])
		ifTrue: [ workSession ownedProcessesStoppedBy: anOperation ]
]

{ #category : 'operations' }
GtLWorkSessionTarget >> operations [
	"What ran on me, from both my journals, read again only after one of their files changed: views ask often."

	^ self operationsFrom: self readings
]

{ #category : 'operations' }
GtLWorkSessionTarget >> readings [
	"One reading of each of my journals, kept while their files are unchanged (their names, sizes and modification times)."

	| aStamp |
	aStamp := self journals collect: [ :aJournal | aJournal files collect: [ :each | {each basename. each size. each modificationTime} ] ].
	(readings notNil and: [ readings key = aStamp ]) ifTrue: [ ^ readings value ].
	readings := aStamp -> (self journals collect: [ :each | each read ]).
	^ readings value
]

{ #category : 'repairing' }
GtLWorkSessionTarget >> refusalToUndo: anOperation [
	"A Refresh or Update replaces the image; once a later one (after it in my journal) swapped in a newer image, an Undo of the earlier one would undo into an image that is gone and could forget work the newer image replays, so it is refused."

	| theOperations theLater aSwapped |
	(self replacesTheImage: anOperation) ifFalse: [ ^ nil ].
	theOperations := self operations.
	theLater := theOperations
			allButFirst: (theOperations findFirst: [ :each | each id = anOperation id ]).
	aSwapped := theLater
			detect: [ :each | (self replacesTheImage: each) and: [ self hasSwapped: each ] ]
			ifNone: [ ^ nil ].
	^ anOperation label , ' cannot be undone: ' , aSwapped label , ' ('
		, aSwapped id , ') swapped in a newer image since'
]

{ #category : 'registering' }
GtLWorkSessionTarget >> register [
	environment addTarget: self

]

{ #category : 'repairing' }
GtLWorkSessionTarget >> replacesTheImage: anOperation [
	^ workSession workbench registry replacesTheImage: anOperation kindKey asSymbol
]

{ #category : 'initialization' }
GtLWorkSessionTarget >> setWorkSession: aWorkSession [
	workSession := aWorkSession
]

{ #category : 'repairs' }
GtLWorkSessionTarget >> stoppedTheImage: anOperation [
	"Whether a step of anOperation stopped the process tree of my work session's image process."

	| anImage |
	anImage := workSession imageController imageProcess ifNil: [ ^ false ].
	^ anOperation plan steps
		anySatisfy: [ :each | 
			each action stopsProcessTree
				and: [ each action pid = anImage identity pid
						and: [ (anOperation stateOfStep: each) = #done ] ] ]
]

{ #category : 'operations' }
GtLWorkSessionTarget >> submit: anOperation confirmed: aDigest [
	"Through my work session's queue and its gate, as every operation of my work session."

	^ workSession queue
		submit: anOperation
		gate: [ anOperation gateRefusalIn: workSession status ]
		confirmedBy: [ aDigest ]
]

{ #category : 'registering' }
GtLWorkSessionTarget >> unregister [
	environment removeTarget: self

]

{ #category : 'accessing' }
GtLWorkSessionTarget >> workSession [
	^ workSession
]
