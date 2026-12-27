"
I am one line of a journal as the Journal views show it: its time, its work session, its operation and event, and what it means in words.

A line is a JSON object of a work session's `journal.jsonl` or of the workbench's. I say what it means with the plan of its operation, so a step is named by its label ({{gtMethod:GtLWorkbenchJournalLineRow class>>#whatOf:plan:}}); a line of no operation (a change of state no operation made, the lease taken, an image that ended by itself) is said in words too. The Journal views of a workbench ({{gtMethod:GtLWorkbench>>#gtJournalFor:}}) and of a work session ({{gtMethod:GtLWorkSession>>#gtJournalFor:}}) list me, newest first, after the journal's problems ({{gtClass:GtLWorkbenchJournalProblemRow}}); a row opens its line.
"
Class {
	#name : 'GtLWorkbenchJournalLineRow',
	#superclass : 'Object',
	#instVars : [
		'workSessionName',
		'line',
		'plan'
	],
	#category : 'Gt4Llm-Workbench-Status',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Status'
}

{ #category : 'printing' }
GtLWorkbenchJournalLineRow class >> count: anInteger of: aNoun [
	^ anInteger printString , ' ' , aNoun , (anInteger = 1 ifTrue: [ '' ] ifFalse: [ 's' ])
]

{ #category : 'printing' }
GtLWorkbenchJournalLineRow class >> inWords: aValueOrNil after: aPrefix before: aSuffix [
	^ aValueOrNil ifNil: [ '' ] ifNotNil: [ aPrefix , aValueOrNil asString , aSuffix ]
]

{ #category : 'printing' }
GtLWorkbenchJournalLineRow class >> labelOfStep: anIndexOrNil in: aPlanRecordOrNil [
	anIndexOrNil ifNil: [ ^ '' ].
	^ (self stepsIn: aPlanRecordOrNil)
		detect: [ :each | (each at: 'index' ifAbsent: [ nil ]) = anIndexOrNil ]
		ifFound: [ :each | (each at: 'label' ifAbsent: [ 'step ' , anIndexOrNil printString ]) asString ]
		ifNone: [ 'step ' , anIndexOrNil printString ]
]

{ #category : 'instance creation' }
GtLWorkbenchJournalLineRow class >> plansIn: theLines [
	"The plan of each operation, by the id its lines carry, from its started or refused line."

	| thePlans |
	thePlans := Dictionary new.
	theLines
		do: [ :each | 
			((#('started' 'refused') includes: (each at: 'event' ifAbsent: [ nil ]))
				and: [ (each at: 'operation' ifAbsent: [ nil ]) notNil ])
				ifTrue: [ (((each at: 'data' ifAbsent: [ nil ]) ifNil: [ Dictionary new ]) at: 'plan' ifAbsent: [ nil ])
						ifNotNil: [ :aPlan | aPlan isDictionary ifTrue: [ thePlans at: (each at: 'operation') put: aPlan ] ] ] ].
	^ thePlans
]

{ #category : 'printing' }
GtLWorkbenchJournalLineRow class >> stepsIn: aPlanRecordOrNil [
	"The step records of a plan record, or none when they are of another type."

	| theSteps |
	aPlanRecordOrNil isDictionary ifFalse: [ ^ #() ].
	theSteps := aPlanRecordOrNil at: 'steps' ifAbsent: [ nil ].
	(theSteps isCollection
		and: [ theSteps isString not and: [ theSteps isDictionary not ] ])
		ifFalse: [ ^ #() ].
	^ theSteps select: [ :each | each isDictionary ]
]

{ #category : 'printing' }
GtLWorkbenchJournalLineRow class >> timeOf: aTimeOrNil [
	"The time of a line, or nil when it is not a string of a time (a line of another shape is still shown)."

	aTimeOrNil isString ifFalse: [ ^ nil ].
	^ [ GtLTraceEntry timeFrom: aTimeOrNil ]
		on: Error
		do: [ :anError | anError return: nil ]
]

{ #category : 'printing' }
GtLWorkbenchJournalLineRow class >> whatOf: aLine plan: aPlanRecordOrNil [
	"One line of a journal in words: what an operation's event says, with the label of its step from its operation's plan, or what a line of no operation says."

	| aData anEvent |
	aData := aLine at: 'data' ifAbsent: [ nil ].
	aData isDictionary ifFalse: [ aData := Dictionary new ].
	anEvent := (aLine at: 'event' ifAbsent: [ '' ]) asString.
	(aLine at: 'operation' ifAbsent: [ nil ]) ifNil: [ ^ self whatOfOther: anEvent data: aData ].
	^ self
		whatOfEvent: anEvent
		data: aData
		step: (self labelOfStep: (aLine at: 'step' ifAbsent: [ nil ]) in: aPlanRecordOrNil)
		plan: (aPlanRecordOrNil ifNil: [ Dictionary new ])
]

{ #category : 'printing' }
GtLWorkbenchJournalLineRow class >> whatOfEvent: anEvent data: aData step: aStepLabel plan: aPlanRecord [
	| aText |
	aText := [ :aKey | (aData at: aKey ifAbsent: [ nil ]) ifNil: [ '' ] ifNotNil: [ :aValue | aValue asString ] ].
	anEvent = 'started' ifTrue: [ ^ self whatOfStart: aData plan: aPlanRecord ].
	anEvent = 'refused' ifTrue: [ ^ 'refused: ' , (aText value: 'reason') ].
	anEvent = 'ended' ifTrue: [ ^ (aText value: 'state') , (self inWords: (aData at: 'reason' ifAbsent: [ nil ]) after: ': ' before: '') ].
	anEvent = 'stepChecked'
		ifTrue: [ ^ aStepLabel , ': checked ' , (aText value: 'state') , (self inWords: (aData at: 'reason' ifAbsent: [ nil ]) after: ' (' before: ')') ].
	anEvent = 'stepStarted' ifTrue: [ ^ aStepLabel , ': started' ].
	anEvent = 'stepEnded'
		ifTrue: [ ^ aStepLabel , ': ' , (aText value: 'state') , (self inWords: (aData at: 'message' ifAbsent: [ nil ]) after: ' (' before: ')') ].
	anEvent = 'committed' ifTrue: [ ^ aStepLabel , ': committed' ].
	anEvent = 'compensationRecorded' ifTrue: [ ^ aStepLabel , ': its undo is ' , (aText value: 'label') ].
	anEvent = 'compensationStarted' ifTrue: [ ^ 'undo started: ' , (aText value: 'label') ].
	anEvent = 'compensated' ifTrue: [ ^ 'undo ' , (aText value: 'state') , ': ' , (aText value: 'label') ].
	anEvent = 'cancelRequested' ifTrue: [ ^ 'cancel asked for' ].
	^ anEvent
]

{ #category : 'printing' }
GtLWorkbenchJournalLineRow class >> whatOfOther: anEvent data: aData [
	"A line of no operation: a change of state no operation made, the baseline, the lease, the head of a generation, or an image that ended by itself (its summary)."

	| aText |
	aText := [ :aKey | 
		(aData at: aKey ifAbsent: [ nil ])
			ifNil: [ '?' ]
			ifNotNil: [ :aValue | aValue asString ] ].
	anEvent = 'observation'
		ifTrue: [ ^ (aText value: 'from') , ' → ' , (aText value: 'to')
				, ', no operation made it'
				, ((aData at: 'unobservedSince' ifAbsent: [ nil ])
						ifNil: [ '' ]
						ifNotNil: [ :aTime | 
							', while no workbench image ran (since '
								, ((self timeOf: aTime)
										ifNil: [ aTime asString ]
										ifNotNil: [ :aDateAndTime | aDateAndTime asLocal asTime print24 ])
								, ')' ]) ].
	anEvent = 'baseline'
		ifTrue: [ ^ 'observed ' , (aText value: 'state')
				, ', the state the next workbench image compares with' ].
	anEvent = 'leaseTaken'
		ifTrue: [ ^ 'the lease is held by VM session ' , (aText value: 'vmSession')
				, (self
						inWords: (aData at: 'previousVmSession' ifAbsent: [ nil ])
						after: ', taken over from VM session '
						before: '') ].
	anEvent = 'epochsCarried'
		ifTrue: [ ^ 'a rotation carried the epochs of '
				, (self
						count: ((aData at: 'epochs' ifAbsent: [ nil ])
								in: [ :theEpochs | theEpochs isDictionary ifTrue: [ theEpochs size ] ifFalse: [ 0 ] ])
						of: 'target') ].
	^ ((aData at: 'summary' ifAbsent: [ nil ]) ifNil: [ anEvent ]) asString
]

{ #category : 'printing' }
GtLWorkbenchJournalLineRow class >> whatOfStart: aData plan: aPlanRecord [
	"Who asked, how many steps the plan has, and the last outcome its request names (a Delete's)."

	| aRequest |
	aRequest := aPlanRecord at: 'request' ifAbsent: [ nil ].
	^ 'asked by '
		, ((aData at: 'requester' ifAbsent: [ nil ]) ifNil: [ 'API' ]) asString , '; '
		, (self count: (self stepsIn: aPlanRecord) size of: 'step')
		, (self
				inWords: (aRequest isDictionary
						ifTrue: [ aRequest at: 'lastOutcome' ifAbsent: [ nil ] ])
				after: '; its last operation: '
				before: '')
]

{ #category : 'instance creation' }
GtLWorkbenchJournalLineRow class >> workSessionName: aName line: aDictionary plan: aPlanRecordOrNil [
	^ self new setWorkSessionName: aName line: aDictionary plan: aPlanRecordOrNil
]

{ #category : 'accessing' }
GtLWorkbenchJournalLineRow >> eventText [
	^ line at: 'event'
]

{ #category : 'accessing' }
GtLWorkbenchJournalLineRow >> objectToOpen [
	^ line
]

{ #category : 'accessing' }
GtLWorkbenchJournalLineRow >> operationText [
	(line at: 'operation' ifAbsent: [ nil ]) ifNil: [ ^ 'monitor' ].
	^ (plan ifNotNil: [ :aPlan | aPlan at: 'kind' ifAbsent: [ nil ] ]) ifNil: [ '?' ]
]

{ #category : 'printing' }
GtLWorkbenchJournalLineRow >> printOn: aStream [
	aStream
		nextPutAll: workSessionName;
		nextPutAll: ': ';
		nextPutAll: self eventText asString
]

{ #category : 'initialization' }
GtLWorkbenchJournalLineRow >> setWorkSessionName: aName line: aDictionary plan: aPlanRecordOrNil [
	workSessionName := aName.
	line := aDictionary.
	plan := aPlanRecordOrNil
]

{ #category : 'accessing' }
GtLWorkbenchJournalLineRow >> timeText [
	^ (self class timeOf: (line at: 'time' ifAbsent: [ nil ]))
		ifNil: [ '' ]
		ifNotNil: [ :aTime | 
			| aLocalTime |
			aLocalTime := aTime asLocal.
			aLocalTime asDate yyyymmdd , ' ' , aLocalTime asTime print24 ]
]

{ #category : 'accessing' }
GtLWorkbenchJournalLineRow >> whatText [
	^ self class whatOf: line plan: plan
]

{ #category : 'accessing' }
GtLWorkbenchJournalLineRow >> workSessionName [
	^ workSessionName
]
