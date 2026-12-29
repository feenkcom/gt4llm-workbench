"
I am a work session as the target of operations: what the runner admits one operation at a time on, with its journal, its facts and its epoch.

The core judges every plan by its target: my epoch (an operation admitted or ended since the plan was made makes it stale) and my facts ({{gtClass:GtLWorkSessionFactSource}}, and those the monitor's latest probe changed). My journal is `journal.jsonl` in the work session's folder ({{gtMethod:GtLWorkSession>>#journalFile}}); Create and Delete, which make or remove that folder, journal in the workbench target's journal. My id is my work session's name, given when its Create's plan was made, and free again once the work session is deleted: {{gtMethod:GtLWorkSessionOperationTarget>>#operations}} answers, from both journals, only what ran since my latest Create ({{gtMethod:GtLWorkSessionOperationTarget>>#ownLifeOf:}}), so a new work session of a reused name neither shows nor repairs the deleted one's operations.

A repair runs as an operation of my work session ({{gtMethod:GtLWorkSessionOperationTarget>>#newOperationFor:}}) and passes the same submissions and admission ({{gtMethod:GtLWorkSessionOperationTarget>>#submit:confirmed:}}). The repair rules that depend on the work session are mine: an Undo of a Refresh or Update is refused once a later one swapped in a newer image ({{gtMethod:GtLWorkSessionOperationTarget>>#refusalToUndo:}}), and the image a cut Start launched, which the work session holds, is handed over rather than owned ({{gtMethod:GtLWorkSessionOperationTarget>>#nameOfHeldProcessStoppedBy:}}). I am in the operation environment while my work session is in the catalogue and not deleted; the work session a Create makes enters at its submit.
"
Class {
	#name : 'GtLWorkSessionOperationTarget',
	#superclass : 'GtLImageOperationTarget',
	#instVars : [
		'workSession',
		'readings'
	],
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'instance creation' }
GtLWorkSessionOperationTarget class >> workSession: aWorkSession [
	"My id is my work session's, given when its Create's plan was made, and my journal is the one of its folder from the first. I enter the operation environment now only for a work session of the catalogue; the work session a Create makes enters at its submit (GtLWorkSessionSubmissions>>#submit:confirmed:)."

	| anEnvironment aTarget |
	anEnvironment := aWorkSession workbench operationEnvironment.
	aTarget := self new
			setWorkSession: aWorkSession;
			imageController: aWorkSession imageController;
			initializeId: aWorkSession id
				environment: anEnvironment
				journal: (aWorkSession workbench journalOn: aWorkSession journalFile)
				factSource: (GtLWorkSessionFactSource workSession: aWorkSession);
			parentJournal: anEnvironment workbenchTarget journal;
			endHook: [ :anOperation :aSettle | aWorkSession operationEnded: anOperation thenDo: aSettle ];
			yourself.
	((aWorkSession workbench workSessions includes: aWorkSession)
		and: [ aWorkSession isBeingDeleted not ])
		ifTrue: [ anEnvironment addTarget: aTarget ].
	^ aTarget
]

{ #category : 'accessing' }
GtLWorkSessionOperationTarget >> endHookTimeout [
	"The setting endHookTimeout: the end hook waits for the monitor's next probe."

	^ workSession workbench settings endHookTimeout
]

{ #category : 'repairing' }
GtLWorkSessionOperationTarget >> hasSwapped: anOperation [
	"Whether anOperation's swap of the new image ran to its end: the swap is the commit point of a kind that replaces the image."

	^ anOperation plan steps
		anySatisfy: [ :each | each isCommitPoint and: [ (anOperation stateOfStep: each) = #done ] ]
]

{ #category : 'operations' }
GtLWorkSessionOperationTarget >> isOfItsLife: anOperation [
	^ self operations anySatisfy: [ :each | each id = anOperation id ]
]

{ #category : 'repairing' }
GtLWorkSessionOperationTarget >> nameOfHeldProcessStoppedBy: anAction [
	"My work session's agent image, when anAction stops it: the work session holds the image it spawned or adopted (the monitor adopts the still living image of a cut Start), so the cut Start no longer owns it, and an Undo that stops it quits it without saving."

	| anIdentity |
	anAction stopsProcessTree ifFalse: [ ^ nil ].
	anIdentity := workSession imageController identity ifNil: [ ^ nil ].
	(anIdentity pid = anAction pid
		and: [ anIdentity startTime = anAction startTime ]) ifFalse: [ ^ nil ].
	^ 'the agent image of this work session'
]

{ #category : 'operations' }
GtLWorkSessionOperationTarget >> newOperationFor: aPlan [
	"A plan made outside my work session's planners (a repair: Undo, Plan again, Accept as is) runs as an operation of my work session, as every operation on me does."

	^ GtLWorkSessionOperation plan: aPlan workSession: workSession
]

{ #category : 'repairs' }
GtLWorkSessionOperationTarget >> noteOutcomeOf: anOperation [
	"A repair, such as the Undo of a cut Create, may stop the image process that the cut operation owned: once it ended, an image process it stopped is no longer my work session's, so the monitor does not take its end for a crash. An image that ended on its own while another repair ran is still a crash."

	super noteOutcomeOf: anOperation.
	(anOperation isRepair and: [ self stoppedTheImage: anOperation ])
		ifTrue: [ workSession ownedProcessesStoppedBy: anOperation ]
]

{ #category : 'operations' }
GtLWorkSessionOperationTarget >> operations [
	"What ran on me, from both my journals, read again only after one of their files changed: views ask often."

	^ self operationsFrom: self readings
]

{ #category : 'operations' }
GtLWorkSessionOperationTarget >> ownLifeOf: theOperations [
	"A work session's name is its id, and it is free again once the work session is deleted: a work session's life starts at its latest Create, so a new work session of a reused name neither shows nor repairs the operations of the deleted one. theOperations come in the order of my journals: the parent's (Create, Delete) in line order, then my own, which a Delete removes with my folder."

	| anIndex |
	anIndex := theOperations findLast: [ :each | each kindKey asString = 'create' ].
	anIndex = 0 ifTrue: [ ^ theOperations ].
	^ theOperations copyFrom: anIndex to: theOperations size
]

{ #category : 'operations' }
GtLWorkSessionOperationTarget >> readings [
	"One reading of each of my journals, kept while their files are unchanged (their names, sizes and modification times)."

	| aStamp |
	aStamp := self journals collect: [ :aJournal | aJournal files collect: [ :each | {each basename. each size. each modificationTime} ] ].
	(readings notNil and: [ readings key = aStamp ]) ifTrue: [ ^ readings value ].
	readings := aStamp -> (self journals collect: [ :each | each read ]).
	^ readings value
]

{ #category : 'repairing' }
GtLWorkSessionOperationTarget >> refusalToUndo: anOperation [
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
GtLWorkSessionOperationTarget >> register [
	environment addTarget: self

]

{ #category : 'repairing' }
GtLWorkSessionOperationTarget >> replacesTheImage: anOperation [
	^ workSession workbench registry replacesTheImage: anOperation kindKey asSymbol
]

{ #category : 'initialization' }
GtLWorkSessionOperationTarget >> setWorkSession: aWorkSession [
	workSession := aWorkSession
]

{ #category : 'repairs' }
GtLWorkSessionOperationTarget >> stoppedTheImage: anOperation [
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
GtLWorkSessionOperationTarget >> submit: anOperation confirmed: aDigest [
	"Through my work session's submissions, as every operation of my work session."

	^ workSession submissions submit: anOperation confirmed: aDigest
]

{ #category : 'registering' }
GtLWorkSessionOperationTarget >> unregister [
	environment removeTarget: self

]

{ #category : 'accessing' }
GtLWorkSessionOperationTarget >> workSession [
	^ workSession
]
