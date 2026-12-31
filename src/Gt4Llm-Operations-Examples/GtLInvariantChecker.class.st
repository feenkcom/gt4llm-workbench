"
I am a randomized checker of the operation core: one random sequence of operations and faults, reproducible from its seed.

I run the sequence and check the invariants of the core after it.

The sequence runs against two images (two environments and runners, vm1 and vm2) on one fake host, each target with a {{gtClass:GtLInvariantCheckedJournal}}. It holds 5 to 11 actions chosen by the seed ({{gtMethod:GtLInvariantChecker>>#step}}), such as submits of plans of {{gtClass:GtLExampleSettingAction}} steps that succeed, fail, wait at a gate, own a process or pass a commit point; child operations; Undo, Plan again, Retry and Accept as is; cancels and terminates, also of a submitter; the lease moving to the other image; a full disk; a restart of an image; concurrent submits; a journal that rotates. With chaos (the default; {{gtMethod:GtLInvariantChecker class>>#calmSeed:}} leaves it out) a process cancels, terminates or moves the lease 0 to 7 ms after a submit, wherever the operation got to.

After each action every live operation must settle within 3 s, and at the end every operation must end. Then I check the invariants, numbered I1 to I11 in my violations: no lost update of a setting, an undo never re-applies, every admitted operation ends and reads back, only the lease holder writes, the epoch never goes back, no wait outlasts its timeout, repairs are exclusive, write-ahead undo, an operation undoes its own steps, an Undo is complete, and every started line carries its plan's epoch plus one ({{gtMethod:GtLInvariantChecker>>#check}}). A write of an image that has just lost the lease, allowed under its own lease, is the accepted window: counted apart, not a violation.

{{gtMethod:GtLInvariantChecker class>>#seed:}} makes me, {{gtMethod:GtLInvariantChecker>>#run}} answers the violations (empty when every invariant held), and {{gtMethod:GtLInvariantChecker>>#actions}} tells what the sequence did. {{gtMethod:GtLInvariantChecker class>>#violationsOfSeeds:}} runs many seeds. {{gtClass:GtLInvariantCheckerExamples}} runs me; the examples of a client use me too.
"
Class {
	#name : 'GtLInvariantChecker',
	#superclass : 'Object',
	#instVars : [
		'seed',
		'random',
		'host',
		'images',
		'targets',
		'workbenches',
		'shadow',
		'holder',
		'violations',
		'windowViolations',
		'windowCount',
		'windowKeys',
		'windowOperations',
		'gates',
		'operations',
		'epochs',
		'actions',
		'values',
		'lateNotes',
		'usedValues',
		'lock',
		'leaseCount',
		'leaseLog',
		'isChaotic',
		'restarts',
		'imageLimit',
		'shownPlans'
	],
	#category : 'Gt4Llm-Operations-Examples-Support',
	#package : 'Gt4Llm-Operations-Examples',
	#tag : 'Support'
}

{ #category : 'instance creation' }
GtLInvariantChecker class >> calmSeed: anInteger [
	"A sequence without the chaos actions."

	^ (self seed: anInteger)
		beCalm;
		yourself
]

{ #category : 'instance creation' }
GtLInvariantChecker class >> seed: anInteger [
	^ self new setSeed: anInteger
]

{ #category : 'running' }
GtLInvariantChecker class >> violationsOfSeeds: anInterval [
	"Seed -> violations, for the seeds that found something outside the accepted window."

	^ (anInterval collect: [ :each | each -> (self seed: each) run ]) reject: [ :each | each value isEmpty ]
]

{ #category : 'actions' }
GtLInvariantChecker >> acceptAsIs [
	self repairWith: [ :anOperation :aTarget | anOperation planAcceptAsIsOn: aTarget ] named: 'accept as is'
]

{ #category : 'accessing' }
GtLInvariantChecker >> actions [
	^ actions
]

{ #category : 'initialization' }
GtLInvariantChecker >> beCalm [
	isChaotic := false
]

{ #category : 'actions' }
GtLInvariantChecker >> cancelOrTerminate [
	| theLive anOperation |
	theLive := self liveOperations.
	theLive ifEmpty: [ ^ self ].
	anOperation := theLive at: (random nextInteger: theLive size).
	random next < 0.5
		ifTrue: [ actions add: 'cancel ' , anOperation id.
			anOperation cancel ]
		ifFalse: [ actions add: 'terminate ' , anOperation id.
			anOperation terminate ]
]

{ #category : 'actions' }
GtLInvariantChecker >> chaos [
	"Chaos: a plan that sets two keys and fails at the end (so it undoes), and a process that, 0 to 7 ms after the submit, moves the lease, cancels the operation or terminates its process, wherever it got to (in a step, an append, the undo or the end)."

	| aTarget anOperation aKind aDelay aProcess |
	aTarget := self holderTarget.
	anOperation := aTarget environment runner
			submit: (self
					planOf: (Dictionary new
							at: 'settings' put: {self newSettingOf: self randomKey. self newSettingOf: self randomKey};
							at: 'fail' put: 'it fails at the end';
							yourself)
					on: aTarget).
	operations add: anOperation -> aTarget.
	aKind := #(#lease #cancel #terminate) at: (random nextInteger: 3).
	aDelay := (random nextInteger: 8) - 1.
	actions add: 'chaos ' , aKind , ' after ' , aDelay printString , ' ms on ' , anOperation id.
	aProcess := [ [ (Delay forMilliseconds: aDelay) wait.
			aKind = #lease ifTrue: [ self leaseChange ].
			aKind = #cancel ifTrue: [ anOperation cancel ].
			aKind = #terminate ifTrue: [ anOperation terminate ] ]
			on: Error
			do: [ :anError | 
				self violate: 'chaos error: ' , anError messageText.
				anError return: nil ] ] forkAt: 25 named: 'GtLInvariantChecker chaos'.
	(self waitUpTo: 3000 until: [ aProcess isTerminated ]) ifFalse: [ self violate: 'I6 the chaos process did not end' ]
]

{ #category : 'checking' }
GtLInvariantChecker >> check [
	| thePlans |
	thePlans := self plans.
	self checkReplayWith: thePlans.
	self checkReadBack.
	self checkRepairsWith: thePlans.
	self checkEpochRule.
	self checkOwnUndo.
	self checkUndoComplete
]

{ #category : 'checking' }
GtLInvariantChecker >> checkEpochRule [
	"I11, the epoch rule: an operation is admitted only on the epoch it was planned at, so its started line carries the plan's epoch + 1."

	self lines
		do: [ :aLine | 
			| aData aPlan |
			((aLine at: 'event' ifAbsent: [ nil ]) = 'started' and: [ (aLine at: 'operation' ifAbsent: [ nil ]) notNil ])
				ifTrue: [ aData := aLine at: 'data'.
					aPlan := aData at: 'plan'.
					(((aPlan at: 'epoch' ifAbsent: [ nil ]) isInteger and: [ (aData at: 'epoch' ifAbsent: [ nil ]) isInteger ])
						and: [ (aData at: 'epoch') ~= ((aPlan at: 'epoch') + 1) ])
						ifTrue: [ self
								violate: 'I11 ' , (aLine at: 'operation') , ' planned at epoch ' , (aPlan at: 'epoch') printString , ' was admitted at '
										, ((aData at: 'epoch') - 1) printString
								key: nil
								operation: (aLine at: 'operation') ] ] ]
]

{ #category : 'checking' }
GtLInvariantChecker >> checkFound [
	"I3 after every action: a reader finds every admitted operation whose group has no ended line yet."

	| theOpen theReaders |
	theOpen := Dictionary new.
	shadow
		do: [ :each | 
			| aLine anId anEvent |
			aLine := each at: #line.
			anId := aLine at: 'operation' ifAbsent: [ nil ].
			anEvent := aLine at: 'event' ifAbsent: [ nil ].
			anId
				ifNotNil: [ anEvent = 'started' ifTrue: [ theOpen at: anId put: (each at: #journal) ].
					anEvent = 'ended' ifTrue: [ theOpen removeKey: anId ifAbsent: [  ] ] ] ].
	theOpen ifEmpty: [ ^ self ].
	theReaders := Dictionary new.
	theOpen
		keysAndValuesDo: [ :anId :aName | 
			((theReaders at: aName ifAbsentPut: [ GtLJournal file: (self journalFileNamed: aName) ]) operationAt: anId)
				ifNil: [ self violate: 'I3 a reader does not find ' , anId , ' (admitted, not ended) after ' , actions last , ' (' , (self filesOf: aName about: anId) , ')' ] ]
]

{ #category : 'checking' }
GtLInvariantChecker >> checkFrom: anAction possible: thePossible by: aName key: anId [
	"I1: a step or an undo that starts finds the value it changes from; otherwise it reverts (or loses) a change it did not make."

	| aKey |
	aKey := anAction at: 'key'.
	((thePossible at: aKey) includes: (anAction at: 'from'))
		ifFalse: [ self
				violate: 'I1 ' , aName , ' sets ' , aKey , ' from ' , (anAction at: 'from') , ' to ' , (anAction at: 'to') , ', but the lines say '
						, aKey , ' is one of ' , (thePossible at: aKey) asArray printString , ': it changes what another operation did'
				key: aKey
				operation: anId ]
]

{ #category : 'checking' }
GtLInvariantChecker >> checkOwnUndo [
	"I9: an operation that ended failed or cancelled has run every undo of its started, uncommitted steps (a undoEnded line for each, whatever its state)."

	| theInfos theExcluded |
	theInfos := Dictionary new.
	theExcluded := self excludedFromUndoChecks.
	self lines
		do: [ :aLine | 
			| anInfo aState |
			anInfo := self noteUndo: aLine in: theInfos.
			(anInfo notNil and: [ (aLine at: 'event' ifAbsent: [ nil ]) = 'ended' ])
				ifTrue: [ aState := (aLine at: 'data') at: 'state' ifAbsent: [ nil ].
					((#('failed' 'cancelled') includes: aState) and: [ (theExcluded includes: (aLine at: 'operation')) not ])
						ifTrue: [ | theLeft |
							theLeft := ((anInfo at: #recorded)
									select: [ :each | ((anInfo at: #started) includes: each value) and: [ ((anInfo at: #undoEnded) includes: each key) not ] ])
									collect: [ :each | each key ].
							theLeft
								ifNotEmpty: [ self
										violate: 'I9 ' , (aLine at: 'operation') , ' ended ' , aState , ' without running its undo ' , theLeft asArray printString
										key: nil
										operation: (aLine at: 'operation') ] ] ] ]
]

{ #category : 'checking' }
GtLInvariantChecker >> checkReadBack [
	"I3 and I5, by a third image that reads the journals as a restart would."

	| aReader aRoot aTarget aWorkbench theOperations theEpoch thePlans |
	aReader := (self environmentOn: host vmSession: 'vm3').
	aReader noteLeaseHolder: 'vm3'.
	aReader register: GtLExamplePlanner new.
	aWorkbench := GtLOperationTarget
			id: 'workbench'
			environment: aReader
			journal: (GtLJournal file: (self journalFileNamed: 'workbench'))
			factSource: GtLBlockFactSource new.
	aRoot := GtLJournal file: (self journalFileNamed: 'root').
	aTarget := GtLOperationTarget
			id: 'installation:gt-1'
			environment: aReader
			journal: (GtLJournal file: (self journalFileNamed: 'gt-1'))
			factSource: (GtLOperationExampleFixtures new factSourceIn: aReader).
	aTarget parentJournal: aRoot.
	theOperations := aTarget operations , aWorkbench operations.
	aTarget journal readProblems , aRoot readProblems , aWorkbench journal readProblems
		do: [ :each | (each includesSubstring: 'no started line') ifTrue: [ self violate: 'I3 ' , each ] ].
	theOperations
		do: [ :each | 
			(#(#done #failed #cancelled #abandoned #interrupted #refused) includes: each state)
				ifFalse: [ self violate: 'I3 ' , each id , ' reads back ' , each state ] ].
	thePlans := self plans.
	theEpoch := 0.
	self lines
		do: [ :each | 
			| aData anEpoch |
			aData := each at: 'data' ifAbsent: [ nil ].
			anEpoch := aData isDictionary ifTrue: [ aData at: 'epoch' ifAbsent: [ nil ] ].
			(anEpoch isInteger
				and: [ ((thePlans at: (each at: 'operation' ifAbsent: [ nil ]) ifAbsent: [ Dictionary new ]) at: 'target' ifAbsent: [ nil ])
						= 'installation:gt-1' ]) ifTrue: [ theEpoch := theEpoch max: anEpoch ] ].
	aTarget epoch < theEpoch
		ifTrue: [ self
				violate: 'I5 a restore reads epoch ' , aTarget epoch printString , ' below ' , theEpoch printString , ' (read: '
						, (aTarget operations collect: [ :each | each id , ' ' , each state , ' ' , (each events collect: [ :anEvent | anEvent name ]) asArray printString ]) asArray printString
						, '; problems: ' , (aTarget journal readProblems , aRoot readProblems) asArray printString , ')' ]
]

{ #category : 'checking' }
GtLInvariantChecker >> checkRepairsWith: thePlans [
	"I7 and I8's first half, from the lines in their order."

	| theDone theEndedDone |
	theDone := Dictionary new.
	theEndedDone := Set new.
	self lines
		do: [ :aLine | 
			| anId anEvent aData |
			anId := aLine at: 'operation' ifAbsent: [ nil ].
			anEvent := aLine at: 'event' ifAbsent: [ nil ].
			aData := aLine at: 'data' ifAbsent: [ Dictionary new ].
			(anId notNil and: [ anEvent = 'started' ])
				ifTrue: [ ((aData at: 'plan') at: 'repairs' ifAbsent: [ nil ])
						ifNotNil: [ :aRoot | 
							((thePlans at: aRoot ifAbsent: [ Dictionary new ]) at: 'repairs' ifAbsent: [ nil ])
								ifNotNil: [ self violate: 'I7 ' , anId , ' repairs the repair ' , aRoot key: nil operation: aRoot ].
							(theDone includesKey: aRoot)
								ifTrue: [ self violate: 'I7 ' , anId , ' started after ' , (theDone at: aRoot) , ' repaired ' , aRoot key: nil operation: aRoot ].
							(theEndedDone includes: aRoot)
								ifTrue: [ self violate: 'I8 ' , anId , ' repairs ' , aRoot , ', whose ended line says done' key: nil operation: aRoot ] ] ].
			(anId notNil and: [ anEvent = 'ended' and: [ (aData at: 'state' ifAbsent: [ nil ]) = 'done' ] ])
				ifTrue: [ theEndedDone add: anId.
					((thePlans at: anId ifAbsent: [ Dictionary new ]) at: 'repairs' ifAbsent: [ nil ])
						ifNotNil: [ :aRoot | 
							(theDone includesKey: aRoot) ifTrue: [ self violate: 'I7 ' , aRoot , ' repaired twice' key: nil operation: aRoot ].
							theDone at: aRoot put: anId ] ] ]
]

{ #category : 'checking' }
GtLInvariantChecker >> checkReplayWith: thePlans [
	"I1, I2 and I8's second half: replay the lines in the order they reached the files, then compare with the world."

	| thePossible theRecorded theBefore theApplied theStarted theUndoable |
	thePossible := Dictionary new.
	theUndoable := Set new.
	self keys do: [ :each | thePossible at: each put: (Set with: 'v0') ].
	theRecorded := Dictionary new.
	theBefore := Dictionary new.
	theApplied := Bag new.
	theStarted := Set new.
	self lines
		do: [ :aLine | 
			| anId anEvent aData aStep |
			anId := aLine at: 'operation' ifAbsent: [ nil ].
			anEvent := aLine at: 'event' ifAbsent: [ nil ].
			aData := aLine at: 'data' ifAbsent: [ Dictionary new ].
			aStep := aLine at: 'step' ifAbsent: [ nil ].
			anId
				ifNotNil: [ anEvent = 'undoRecorded'
						ifTrue: [ ((thePlans at: anId ifAbsent: [ Dictionary new ]) at: 'kind' ifAbsent: [ nil ]) = 'undo'
								ifTrue: [ self violate: 'I2 the Undo ' , anId , ' recorded an undo' key: nil operation: anId ].
							theRecorded at: anId , '#' , (aLine at: 'seq') printString put: (aData at: 'action') ].
					(anEvent = 'undoRecorded' and: [ aStep notNil ]) ifTrue: [ theUndoable add: anId , '#' , aStep printString ].
					(anEvent = 'stepStarted' and: [ aStep notNil ])
						ifTrue: [ theStarted add: anId , '#' , aStep printString.
							((theUndoable includes: anId , '#' , aStep printString) not
								and: [ ((thePlans at: anId ifAbsent: [ Dictionary new ]) at: 'kind' ifAbsent: [ nil ]) ~= 'undo'
										and: [ (self planStep: aStep of: (thePlans at: anId ifAbsent: [ nil ]))
												ifNil: [ false ]
												ifNotNil: [ :aPlanStep | ((aPlanStep at: 'action') at: 'type' ifAbsent: [ nil ]) = 'example.setting' ] ] ])
								ifTrue: [ self violate: 'I8 ' , anId , ' started its step ' , aStep printString , ' with no undo line in the journal' key: nil operation: anId ] ].
					((#('stepStarted' 'stepEnded') includes: anEvent) and: [ aStep notNil ])
						ifTrue: [ (self planStep: aStep of: (thePlans at: anId ifAbsent: [ nil ]))
								ifNotNil: [ :aPlanStep | 
									| anAction aKey aTo aBeforeKey |
									anAction := aPlanStep at: 'action'.
									(anAction at: 'type' ifAbsent: [ nil ]) = 'example.setting'
										ifTrue: [ aKey := anAction at: 'key'.
											aTo := anAction at: 'to'.
											aBeforeKey := anId , '#' , aStep printString.
											anEvent = 'stepStarted'
												ifTrue: [ self checkFrom: anAction possible: thePossible by: aBeforeKey key: anId.
													theBefore at: aBeforeKey put: (thePossible at: aKey) copy.
													(thePossible at: aKey) add: aTo ].
											anEvent = 'stepEnded'
												ifTrue: [ | aState |
													aState := aData at: 'state' ifAbsent: [ nil ].
													(#('done' 'cancelled') includes: aState)
														ifTrue: [ thePossible at: aKey put: (Set with: aTo).
															(aPlanStep at: 'undoes' ifAbsent: [ nil ]) ifNotNil: [ :anUndone | theApplied add: anUndone ] ].
													aState = 'failed'
														ifTrue: [ thePossible at: aKey put: (theBefore at: aBeforeKey ifAbsent: [ thePossible at: aKey ]) ] ] ] ] ].
					anEvent = 'undoStarted'
						ifTrue: [ | anUndoKey |
							anUndoKey := anId , '#' , (aData at: 'of') printString.
							(theStarted includes: anId , '#' , aStep printString)
								ifFalse: [ self
										violate: 'I8 ' , anId , ' started the undo of its step ' , aStep printString , ', which has no stepStarted line'
										key: nil
										operation: anId ].
							(theRecorded at: anUndoKey ifAbsent: [ nil ])
								ifNotNil: [ :anAction | 
									(anAction at: 'type' ifAbsent: [ nil ]) = 'example.setting'
										ifTrue: [ self checkFrom: anAction possible: thePossible by: anUndoKey key: anId.
											theBefore at: anUndoKey put: (thePossible at: (anAction at: 'key')) copy.
											(thePossible at: (anAction at: 'key')) add: (anAction at: 'to') ] ] ].
					anEvent = 'undoEnded'
						ifTrue: [ | anUndoKey aState |
							anUndoKey := anId , '#' , (aData at: 'of') printString.
							aState := aData at: 'state' ifAbsent: [ nil ].
							aState = 'done' ifTrue: [ theApplied add: anUndoKey ].
							(theRecorded at: anUndoKey ifAbsent: [ nil ])
								ifNotNil: [ :anAction | 
									(anAction at: 'type' ifAbsent: [ nil ]) = 'example.setting'
										ifTrue: [ aState = 'done' ifTrue: [ thePossible at: (anAction at: 'key') put: (Set with: (anAction at: 'to')) ].
											aState = 'failed'
												ifTrue: [ thePossible
														at: (anAction at: 'key')
														put: (theBefore at: anUndoKey ifAbsent: [ thePossible at: (anAction at: 'key') ]) ] ] ] ] ] ].
	theApplied asSet
		do: [ :each | 
			(theApplied occurrencesOf: each) > 1
				ifTrue: [ self
						violate: 'I2 the undo ' , each , ' ran done ' , (theApplied occurrencesOf: each) printString , ' times'
						key: ((theRecorded at: each ifAbsent: [ nil ]) ifNotNil: [ :anAction | anAction at: 'key' ifAbsent: [ nil ] ])
						operation: (each copyUpTo: $#) ] ].
	self keys
		do: [ :each | 
			| aValue |
			aValue := GtLExampleSettingAction valueIn: 'gt-1' key: each on: host.
			((thePossible at: each) includes: aValue)
				ifFalse: [ self
						violate: 'I1 ' , each , ' is ' , aValue printString , ' where the lines say ' , (thePossible at: each) asArray printString
						key: each
						operation: nil ] ]
]

{ #category : 'checking' }
GtLInvariantChecker >> checkUndoComplete [
	"I10: an Undo that ended done ran (as a step) every undo that was pending for its operation when it started: the operation's and its repairs' own, less what earlier Undo steps ran."

	| theInfos thePlans theRepairsOf theUndoneBy thePendingAtStart theExcluded |
	theInfos := Dictionary new.
	thePlans := self plans.
	theRepairsOf := Dictionary new.
	theUndoneBy := Dictionary new.
	thePendingAtStart := Dictionary new.
	theExcluded := self excludedFromUndoChecks.
	self lines
		do: [ :aLine | 
			| anId anEvent aPlan aRoot |
			self noteUndo: aLine in: theInfos.
			anId := aLine at: 'operation' ifAbsent: [ nil ].
			anEvent := aLine at: 'event' ifAbsent: [ nil ].
			aPlan := anId ifNotNil: [ thePlans at: anId ifAbsent: [ nil ] ].
			aRoot := aPlan ifNotNil: [ aPlan at: 'repairs' ifAbsent: [ nil ] ].
			(anEvent = 'started' and: [ aRoot notNil ])
				ifTrue: [ (aPlan at: 'kind') = 'undo'
						ifTrue: [ | thePending |
							thePending := (self ownPendingIn: (self undoInfoOf: aRoot in: theInfos)) asSet.
							((theRepairsOf at: aRoot ifAbsent: [ #() ]) reject: [ :each | ((thePlans at: each) at: 'kind') = 'undo' ])
								do: [ :each | thePending addAll: (self ownPendingIn: (self undoInfoOf: each in: theInfos)) ].
							thePending := thePending reject: [ :each | (theUndoneBy at: aRoot ifAbsent: [ #() ]) includes: each ].
							thePendingAtStart at: anId put: thePending ].
					(theRepairsOf at: aRoot ifAbsentPut: [ OrderedCollection new ]) add: anId ].
			(anEvent = 'stepEnded'
				and: [ aRoot notNil
						and: [ (aPlan at: 'kind') = 'undo' and: [ #('done' 'skipped') includes: ((aLine at: 'data') at: 'state' ifAbsent: [ nil ]) ] ] ])
				ifTrue: [ (self planStep: (aLine at: 'step') of: aPlan)
						ifNotNil: [ :aStep | (aStep at: 'undoes' ifAbsent: [ nil ]) ifNotNil: [ :aKey | (theUndoneBy at: aRoot ifAbsentPut: [ Set new ]) add: aKey ] ] ].
			(anEvent = 'ended'
				and: [ aRoot notNil
						and: [ (aPlan at: 'kind') = 'undo' and: [ ((aLine at: 'data') at: 'state') = 'done' and: [ (theExcluded includes: anId) not ] ] ] ])
				ifTrue: [ | theRan theLeft |
					theRan := (((aPlan at: 'steps') ifNil: [ #() ]) collect: [ :each | each at: 'undoes' ifAbsent: [ nil ] ]) asSet.
					theLeft := (thePendingAtStart at: anId ifAbsent: [ #() ]) reject: [ :each | theRan includes: each ].
					theLeft
						ifNotEmpty: [ self
								violate: 'I10 the Undo ' , anId , ' of ' , aRoot , ' ended done and left ' , theLeft asArray printString
								key: nil
								operation: aRoot ] ] ]
]

{ #category : 'actions' }
GtLInvariantChecker >> concurrentSubmits [
	"Several processes submit at once; one may be held in the planner's gate (outside the runner's lock) while the target's restore is forgotten."

	| aTarget theDone theProcesses aHold aCount |
	aTarget := self holderTarget.
	aCount := 2 + (random nextInteger: 3).
	aHold := random next < 0.5 ifTrue: [ self newGate ] ifFalse: [ nil ].
	theDone := 0.
	theProcesses := (1 to: aCount)
			collect: [ :anIndex | 
				| aPlan |
				aPlan := self
						planOf: (Dictionary new
								at: 'settings' put: {self newSettingOf: self randomKey};
								yourself)
						on: aTarget.
				(anIndex = 1 and: [ aHold notNil ])
					ifTrue: [ aPlan request at: 'holdGateUntil' put: aHold ].
				[ [ operations add: (aTarget environment runner submit: aPlan) -> aTarget ]
					on: Error
					do: [ :anError | 
						self violate: 'error in a submit: ' , anError messageText.
						anError return: nil ].
				theDone := theDone + 1 ] forkAt: 21 named: 'checker submit' ].
	actions
		add: 'concurrent submits ' , aCount printString
				, (aHold ifNil: [ '' ] ifNotNil: [ ', one held' ]).
	aHold
		ifNotNil: [ self waitUpTo: 1000 until: [ GtLExamplePlanner isHeld: aHold ].
			aTarget forgetRestore.
			GtLExampleGateAction open: aHold ].
	(self waitUpTo: 3000 until: [ theDone = aCount ])
		ifFalse: [ self violate: 'I6 a submit did not return within 3 s'.
			theProcesses do: [ :each | GtLProcessTerminator terminate: each ] ]
]

{ #category : 'accessing' }
GtLInvariantChecker >> critical: aBlock [
	"My lock orders the lease changes, the bytes of each line and each setting's write (the independent lease log of I4). The wait for it is bounded: a lock held for 3 s, such as one whose owner ended without releasing it, is an I6 violation, and aBlock then runs under a new lock, so a run reports it instead of waiting forever."

	| aLock aDone aResult aDeadline anOwner |
	aDone := false.
	aDeadline := Time millisecondClockValue + 3000.
	[ aLock := lock.
	aLock
		tryEnterCritical: [ aDone := true.
			aResult := aBlock value ]
		ifLocked: [ nil ].
	aDone or: [ Time millisecondClockValue > aDeadline ] ]
		whileFalse: [ (Delay forMilliseconds: 1) wait ].
	aDone ifTrue: [ ^ aResult ].
	anOwner := aLock instVarNamed: 'owner'.
	self
		violate: 'I6 the checker''s lock was held for 3 s by '
				, (anOwner
						ifNil: [ 'no process' ]
						ifNotNil: [ :aProcess | 
							aProcess name asString
								, (aProcess isTerminated ifTrue: [ ' (ended)' ] ifFalse: [ '' ]) ]).
	lock == aLock ifTrue: [ lock := Mutex new ].
	^ lock critical: aBlock
]

{ #category : 'actions' }
GtLInvariantChecker >> diskFull [
	"The file system refuses a chosen line of the holder's journal (not the lease)."

	| anEvent aSkip |
	anEvent := #('started' 'stepChecked' 'undoRecorded' 'stepStarted' 'stepEnded' 'undoStarted' 'undoEnded' 'ended')
			at: (random nextInteger: 8).
	aSkip := (random nextInteger: 3) - 1.
	actions add: 'disk full on ' , holder , '''s ' , (aSkip + 1) printString , '. next ' , anEvent , ' line'.
	self holderTarget journal fail: anEvent after: aSkip
]

{ #category : 'private' }
GtLInvariantChecker >> environmentOn: aHost vmSession: aString [
	"Waits poll every 2 ms, so a sequence does not wait for the production poll."

	^ (GtLOperationEnvironment role: 'launcher' vmSession: aString host: aHost)
		poller: (GtLConditionPoller new pollInterval: 2 milliSeconds);
		yourself
]

{ #category : 'checking' }
GtLInvariantChecker >> excludedFromUndoChecks [
	"Operations with a journal problem (a refused line): their lines are not the whole story."

	^ ((operations collect: [ :each | each key ]) select: [ :each | each journalProblems notEmpty ]) collect: [ :each | each id ]
]

{ #category : 'actions' }
GtLInvariantChecker >> factsChange [
	"A cached fact of the target changes while a plan is judged outside the runner's mutex."

	| aTarget aPlan aProcess |
	aTarget := self holderTarget.
	aPlan := self
			planOf: (Dictionary new
					at: 'settings' put: {self newSettingOf: self randomKey};
					yourself)
			on: aTarget.
	actions add: 'the facts of gt-1 change while ' , aPlan id , ' is judged'.
	aProcess := [ [ operations
			add: (aTarget environment runner submit: aPlan) -> aTarget ]
			on: Error
			do: [ :anError | 
				self violate: 'error in a submit: ' , anError messageText.
				anError return: nil ] ] forkAt: 21 named: 'checker submit'.
	(Delay forMilliseconds: (random nextInteger: 3) - 1) wait.
	aTarget recordChangeOfFact: nil.
	(self waitUpTo: 3000 until: [ aProcess isTerminated ])
		ifFalse: [ self violate: 'I6 a submit did not return within 3 s' ]
]

{ #category : 'checking' }
GtLInvariantChecker >> filesOf: aName about: anId [
	"Diagnostics of a violation: per file of the journal, its lines (operation and event), and the shadow's lines of anId."

	| aJournal |
	aJournal := GtLJournal file: (self journalFileNamed: aName).
	^ String
		streamContents: [ :aStream | 
			{aJournal rotation rotatedFile.
				aJournal rotation newRotatedFile.
				aJournal file}
				do: [ :aFile | 
					aStream
						nextPutAll: aFile basename;
						nextPutAll: ': '.
					aFile exists
						ifTrue: [ (aJournal rotation decodedLinesOf: aFile)
								do: [ :each | 
									each value isDictionary
										ifTrue: [ aStream
												nextPutAll: ((each value at: 'operation' ifAbsent: [ nil ])
														ifNil: [ '-' ]
														ifNotNil: [ :anOp | anOp copyReplaceAll: 'launcher-' with: '' ]);
												nextPut: $:;
												nextPutAll: (each value at: 'event' ifAbsent: [ '?' ]) asString;
												space ] ] ]
						ifFalse: [ aStream nextPutAll: 'none' ].
					aStream nextPutAll: '; ' ].
			aStream nextPutAll: 'shadow: '.
			shadow
				do: [ :each | 
					((each at: #line) at: 'operation' ifAbsent: [ nil ]) = anId
						ifTrue: [ aStream
								nextPutAll: ((each at: #line) at: 'event' ifAbsent: [ '?' ]) asString;
								nextPut: $@;
								nextPutAll: (each at: #journal) asString;
								space ] ] ]
]

{ #category : 'running' }
GtLInvariantChecker >> finish [
	self noteLateHolders.
	gates do: [ :each | GtLExampleGateAction open: each ].
	self liveOperations do: [ :each | (self waitsForTerm: each) ifTrue: [ each cancel ] ].
	(self waitUpTo: 5000 until: [ self liveOperations isEmpty ])
		ifFalse: [ self liveOperations do: [ :each | self violate: 'I3 ' , each id , ' never ended: ' , each summary ] ].
	(self waitUpTo: 3000 until: [ images allSatisfy: [ :each | each runner holders isEmpty ] ])
		ifFalse: [ self violate: 'I6 resources still held after every operation ended' ]
]

{ #category : 'actions' }
GtLInvariantChecker >> forgetRestore [
	| aTarget |
	aTarget := targets at: (random nextInteger: 2).
	actions add: 'forget the restore of ' , aTarget environment ids vmSession.
	aTarget forgetRestore
]

{ #category : 'checking' }
GtLInvariantChecker >> handleError: anError [
	"An error at the bottom of an operation process (Process>>errorHandler:): in a headless image it would quit the image. The process ends here, unless it is terminating already: a process is never terminated twice (GtLProcessTerminator class>>#terminate:), so its unwinding goes on."

	self
		violate: 'an operation process ended with an unhandled error: ' , anError messageText
				, ' (' , Processor activeProcess name asString , ')'.
	Processor activeProcess isTerminating ifTrue: [ ^ nil ].
	Processor activeProcess terminate
]

{ #category : 'accessing' }
GtLInvariantChecker >> holderIndex [
	| anIndex |
	anIndex := images findFirst: [ :each | each ids vmSession = holder ].
	^ anIndex = 0 ifTrue: [ 1 ] ifFalse: [ anIndex ]
]

{ #category : 'accessing' }
GtLInvariantChecker >> holderTarget [
	^ targets at: self holderIndex
]

{ #category : 'checking' }
GtLInvariantChecker >> isWindowKey: aKey operation: anId [
	"Whether a violation on aKey or of anId may come from the accepted window: the window touched that key or that operation, or an operation the window touched has a step on that key."

	| thePlans |
	(anId notNil and: [ windowOperations includes: anId ]) ifTrue: [ ^ true ].
	aKey ifNil: [ ^ false ].
	(windowKeys includes: aKey) ifTrue: [ ^ true ].
	thePlans := self plans.
	^ windowOperations
		anySatisfy: [ :each | 
			(((thePlans at: each ifAbsent: [ Dictionary new ]) at: 'steps' ifAbsent: [ #() ]) ifNil: [ #() ])
				anySatisfy: [ :aStep | aStep isDictionary and: [ ((aStep at: 'action' ifAbsent: [ Dictionary new ]) at: 'key' ifAbsent: [ nil ]) = aKey ] ] ]
]

{ #category : 'private' }
GtLInvariantChecker >> journalFileNamed: aName [
	^ host fileAt: (GtLLocation root: 'journals' path: aName , '.jsonl')
]

{ #category : 'private' }
GtLInvariantChecker >> journalNamed: aName in: anEnvironment [
	| aJournal aVmSession |
	aVmSession := anEnvironment ids vmSession.
	aJournal := GtLInvariantCheckedJournal file: (self journalFileNamed: aName).
	aJournal checker: self writer: aVmSession name: aName.
	aJournal writePolicy: [ holder = aVmSession ifTrue: [ nil ] ifFalse: [ holder , ' holds the lease' ] ].
	^ aJournal
]

{ #category : 'accessing' }
GtLInvariantChecker >> keys [
	^ #('a' 'b' 'c')
]

{ #category : 'actions' }
GtLInvariantChecker >> leaseChange [
	"The lease moves to the other image (the old holder froze, or quit). The new holder notes it at once; the old one at once, stale or not, or later, while lease.lock refuses its writes."

	| anOld aNew |
	self noteLateHolders.
	anOld := images at: self holderIndex.
	aNew := images at: 3 - self holderIndex.
	self moveLeaseTo: aNew ids vmSession.
	aNew noteLeaseHolder: holder.
	actions add: 'the lease moves to ' , holder.
	random next < 0.5 ifTrue: [ self noteHolderIn: anOld ] ifFalse: [ lateNotes add: anOld ]
]

{ #category : 'accessing' }
GtLInvariantChecker >> leaseCount [
	"The index of the current holder in my lease log."

	^ leaseCount
]

{ #category : 'private' }
GtLInvariantChecker >> lines [
	^ shadow collect: [ :each | each at: #line ]
]

{ #category : 'accessing' }
GtLInvariantChecker >> liveOperations [
	^ (operations collect: [ :each | each key ]) reject: [ :each | each isEnded or: [ each isRefused ] ]
]

{ #category : 'private' }
GtLInvariantChecker >> moveLeaseTo: aVmSession [
	self
		critical: [ holder := aVmSession.
			leaseLog add: holder.
			leaseCount := leaseLog size ]
]

{ #category : 'accessing' }
GtLInvariantChecker >> newGate [
	| aGate |
	aGate := 'checker-' , seed printString , '-' , (gates size + 1) printString , '-' , (UUID new asString first: 6).
	gates add: aGate.
	^ aGate
]

{ #category : 'accessing' }
GtLInvariantChecker >> newSettingOf: aKey [
	| aValue |
	values := values + 1.
	aValue := 'v' , values printString.
	(usedValues at: aKey) add: aValue.
	^ {aKey.
		((GtLExampleSettingAction valueIn: 'gt-1' key: aKey on: host) ifNil: [ 'v0' ]).
		aValue}
]

{ #category : 'checking' }
GtLInvariantChecker >> noteEpochs [
	"I5 while the sequence runs."

	targets
		do: [ :each |
			| aKnown |
			aKnown := epochs at: each ifAbsent: [ 0 ].
			each knownEpoch < aKnown
				ifTrue: [ self violate: 'I5 the epoch of ' , each environment ids vmSession , ' went back from ' , aKnown printString , ' to ' , each knownEpoch printString ].
			epochs at: each put: (aKnown max: each knownEpoch) ]
]

{ #category : 'actions' }
GtLInvariantChecker >> noteHolderIn: anImage [
	lateNotes remove: anImage ifAbsent: [  ].
	actions add: anImage ids vmSession , ' notes the lease of ' , holder.
	anImage noteLease: (GtLLeaseReading holder: holder stale: random next < 0.5)
]

{ #category : 'actions' }
GtLInvariantChecker >> noteLateHolders [
	lateNotes copy do: [ :each | self noteHolderIn: each ]
]

{ #category : 'checking' }
GtLInvariantChecker >> noteUndo: aLine in: theInfos [
	| anId anEvent aData anInfo |
	anId := aLine at: 'operation' ifAbsent: [ nil ].
	anId ifNil: [ ^ nil ].
	anEvent := aLine at: 'event' ifAbsent: [ nil ].
	aData := (aLine at: 'data' ifAbsent: [ nil ]) ifNil: [ Dictionary new ].
	anInfo := self undoInfoOf: anId in: theInfos.
	anEvent = 'committed' ifTrue: [ (anInfo at: #recorded) removeAll ].
	anEvent = 'undoRecorded' ifTrue: [ (anInfo at: #recorded) add: anId , '#' , (aLine at: 'seq') printString -> (aLine at: 'step') ].
	anEvent = 'stepStarted' ifTrue: [ (anInfo at: #started) add: (aLine at: 'step') ].
	anEvent = 'undoEnded'
		ifTrue: [ (anInfo at: #undoEnded) add: anId , '#' , (aData at: 'of') printString.
			(#('done' 'skipped') includes: (aData at: 'state' ifAbsent: [ nil ])) ifTrue: [ (anInfo at: #undone) add: anId , '#' , (aData at: 'of') printString ] ].
	^ anInfo
]

{ #category : 'checking' }
GtLInvariantChecker >> noteWindow: aText operation: anId key: aKey [
	windowCount := windowCount + 1.
	windowViolations add: 'window: ' , aText.
	anId ifNotNil: [ windowOperations add: anId ].
	aKey ifNotNil: [ windowKeys add: aKey ]
]

{ #category : 'actions' }
GtLInvariantChecker >> openGate [
	| theClosed aGate |
	theClosed := gates reject: [ :each | GtLExampleGateAction isOpen: each ].
	theClosed ifEmpty: [ ^ self ].
	aGate := theClosed at: (random nextInteger: theClosed size).
	actions add: 'open ' , aGate.
	GtLExampleGateAction open: aGate
]

{ #category : 'checking' }
GtLInvariantChecker >> ownPendingIn: anInfo [
	"The keys id#seq of an operation's own undo after its last commit, of started steps, whose undo did not end done or skipped."

	^ ((anInfo at: #recorded)
		select: [ :each | 
			((anInfo at: #started) includes: each value)
				and: [ ((anInfo at: #undone) includes: each key) not ] ])
		collect: [ :each | each key ]
]

{ #category : 'private' }
GtLInvariantChecker >> planOf: aRequest on: aTarget [
	^ GtLExamplePlanner new planFor: aRequest on: aTarget
]

{ #category : 'private' }
GtLInvariantChecker >> planStep: anIndex of: aPlanRecord [
	aPlanRecord isDictionary ifFalse: [ ^ nil ].
	^ ((aPlanRecord at: 'steps' ifAbsent: [ #() ]) ifNil: [ #() ])
		detect: [ :each | each isDictionary and: [ (each at: 'index' ifAbsent: [ nil ]) = anIndex ] ]
		ifNone: [ nil ]
]

{ #category : 'private' }
GtLInvariantChecker >> plans [
	"Operation id -> its plan record, from the started lines."

	| thePlans |
	thePlans := Dictionary new.
	self lines
		do: [ :each | 
			((each at: 'event' ifAbsent: [ nil ]) = 'started' and: [ (each at: 'operation' ifAbsent: [ nil ]) notNil ])
				ifTrue: [ thePlans at: (each at: 'operation') put: ((each at: 'data' ifAbsent: [ Dictionary new ]) at: 'plan' ifAbsent: [ nil ]) ] ].
	^ thePlans
]

{ #category : 'private' }
GtLInvariantChecker >> prepare: anEnvironment [
	anEnvironment
		scheduler: (GtLErrorRecordingScheduler new
				errorRecorder: self;
				yourself);
		register: GtLExamplePlanner new;
		addRunningLimit: (GtLRunningLimit
				named: 'slots'
				limit: [ imageLimit ]
				running: [ #() ])
]

{ #category : 'private' }
GtLInvariantChecker >> randomKey [
	^ self keys at: (random nextInteger: 3)
]

{ #category : 'actions' }
GtLInvariantChecker >> repairWith: aBlock named: aName [
	| aTarget theOperations anOperation |
	aTarget := self holderTarget.
	theOperations := aTarget operations select: [ :each | each plan notNil ].
	theOperations ifEmpty: [ ^ self ].
	anOperation := theOperations at: (random nextInteger: theOperations size).
	actions add: aName , ' of ' , anOperation id.
	operations add: (aTarget environment runner submit: (aBlock value: anOperation value: aTarget)) -> aTarget
]

{ #category : 'actions' }
GtLInvariantChecker >> restart [
	"An image quits (its journals refuse every line and its processes end), and a new VM session of its role takes its place; if it held the lease, the new session holds it."

	| anIndex anOld aNew aVmSession |
	anIndex := random nextInteger: 2.
	anOld := images at: anIndex.
	restarts := restarts + 1.
	aVmSession := 'vm' , anIndex printString , 'r' , restarts printString.
	actions add: anOld ids vmSession , ' quits and ' , aVmSession , ' starts'.
	(targets at: anIndex) journal beCrashed.
	(targets at: anIndex) parentJournal beCrashed.
	(workbenches at: anIndex) journal beCrashed.
	operations
		do: [ :each | 
			| anOperation |
			anOperation := each key.
			(anOperation environment == anOld and: [ anOperation isEnded not ])
				ifTrue: [ anOperation terminate ] ].
	lateNotes remove: anOld ifAbsent: [  ].
	aNew := (self environmentOn: host vmSession: aVmSession).
	self prepare: aNew.
	images at: anIndex put: aNew.
	targets at: anIndex put: (self targetIn: aNew).
	workbenches at: anIndex put: (self workbenchIn: aNew).
	holder = anOld ids vmSession
		ifTrue: [ self moveLeaseTo: aVmSession.
			random next < 0.5 ifTrue: [ self noteHolderIn: (images at: 3 - anIndex) ] ifFalse: [ lateNotes add: (images at: 3 - anIndex) ] ].
	aNew noteLeaseHolder: holder
]

{ #category : 'actions' }
GtLInvariantChecker >> resubmitRefused [
	"A plan refused for its missing confirmation is submitted again under the same id, confirmed."

	| aTarget aPlan aRefused |
	aTarget := self holderTarget.
	aPlan := self planOf: (Dictionary new at: 'settings' put: {self newSettingOf: self randomKey}; yourself) on: aTarget.
	aPlan steps first beLosingWork: 'the old value'.
	actions add: 'submit ' , aPlan id , ' unconfirmed, then confirmed'.
	aRefused := aTarget environment runner submit: aPlan.
	aRefused isRefused ifFalse: [ self violate: aPlan id , ' lost work without its confirmation' ].
	operations add: aRefused -> aTarget.
	operations
		add: (aTarget environment runner
				submit: aPlan
				confirmed: aPlan digest
				requester: 'checker'
				cause: nil
				parent: nil) -> aTarget
]

{ #category : 'actions' }
GtLInvariantChecker >> retry [
	| aTarget |
	aTarget := self holderTarget.
	(aTarget lastOperationOfKind: 'example')
		ifNotNil: [ :aCreate | 
			actions add: 'retry ' , aCreate id.
			operations
				add: (aTarget environment runner
						submit: (GtLOperationExampleFixtures new planRetryOf: aCreate plan request on: aTarget))
						-> aTarget ]
]

{ #category : 'running' }
GtLInvariantChecker >> run [
	"Answers the violations outside the accepted window: empty when every invariant held."

	^ [ [ self setUp.
		(4 + (random nextInteger: 7))
			timesRepeat: [ self step.
				self settle.
				self noteEpochs.
				self checkFound ].
		self finish.
		self check.
		violations ]
		on: Error
		do: [ :anError | 
			self violate: 'error: ' , anError messageText.
			anError return: violations ] ]
		ensure: [ GtLExampleSettingAction writeHook: nil.
			gates do: [ :each | GtLExampleGateAction open: each ] ]
]

{ #category : 'actions' }
GtLInvariantChecker >> runChild [
	"A parent on the workbench target runs a child plan on the installation, and may fail after it."

	| aWorkbench theActions |
	aWorkbench := workbenches at: self holderIndex.
	theActions := OrderedCollection
			with: (GtLExampleRunChildAction
					kind: 'example'
					target: 'installation:gt-1'
					request: (Dictionary new
							at: 'settings' put: {self newSettingOf: self randomKey};
							yourself)).
	random next < 0.5
		ifTrue: [ theActions
				add: (GtLExampleFailAction reason: 'the parent fails after its child') ].
	actions
		add: 'a parent runs a child'
				, (theActions size > 1 ifTrue: [ ' and fails' ] ifFalse: [ '' ]).
	operations
		add: (aWorkbench environment runner
				submit: (GtLOperationExampleFixtures new planOn: aWorkbench with: theActions asArray))
				-> aWorkbench
]

{ #category : 'accessing' }
GtLInvariantChecker >> seed [
	^ seed
]

{ #category : 'initialization' }
GtLInvariantChecker >> setSeed: anInteger [
	seed := anInteger.
	random := Random seed: anInteger.
	violations := OrderedCollection new.
	windowViolations := OrderedCollection new.
	windowCount := 0.
	windowKeys := Set new.
	windowOperations := Set new.
	shadow := OrderedCollection new.
	gates := OrderedCollection new.
	operations := OrderedCollection new.
	epochs := IdentityDictionary new.
	actions := OrderedCollection new.
	lateNotes := IdentitySet new.
	values := 0.
	restarts := 0.
	isChaotic := true.
	usedValues := Dictionary new.
	self keys do: [ :each | usedValues at: each put: (OrderedCollection with: 'v0') ]
]

{ #category : 'running' }
GtLInvariantChecker >> setUp [
	| aFirst aSecond |
	lock := Mutex new.
	aFirst := GtLOperationExampleFixtures new environment.
	host := aFirst host.
	aSecond := self environmentOn: host vmSession: 'vm2'.
	images := {aFirst.
			aSecond}.
	holder := 'vm1'.
	leaseLog := OrderedCollection with: holder.
	leaseCount := 1.
	imageLimit := random nextInteger: 2.
	images do: [ :each | self prepare: each ].
	aSecond noteLeaseHolder: 'vm1'.
	self keys
		do: [ :each | 
			host
				writeJson: (Dictionary new
						at: 'value' put: 'v0';
						yourself)
				to: (GtLExampleSettingAction locationIn: 'gt-1' key: each) ].
	targets := images collect: [ :each | self targetIn: each ].
	workbenches := images collect: [ :each | self workbenchIn: each ].
	GtLExampleSettingAction
		writeHook: [ :aStep :anAction :aWrite | 
			self
				worldWrite: aStep
				action: anAction
				do: aWrite ].
	random next < 0.33
		ifTrue: [ | aSize |
			aSize := 1500 + (random nextInteger: 4000).
			actions add: 'rotate at ' , aSize printString.
			targets do: [ :each | each journal rotation rotateBytes: aSize ] ]
]

{ #category : 'running' }
GtLInvariantChecker >> settle [
	"Every live operation ends, or waits at a closed gate or for TERM, within 3 s (I6)."

	lateNotes copy do: [ :each | random next < 0.3 ifTrue: [ self noteHolderIn: each ] ].
	(self waitUpTo: 3000 until: [ self liveOperations allSatisfy: [ :each | self waits: each ] ])
		ifFalse: [ self liveOperations do: [ :each | (self waits: each) ifFalse: [ self violate: 'I6 ' , each id , ' did not settle: ' , each summary ] ] ]
]

{ #category : 'actions' }
GtLInvariantChecker >> showOrSubmitShown [
	"Shown, then confirmed: a plan shown now is submitted at a later action, after other operations may have run or facts changed."

	| aTarget aPlan |
	shownPlans ifNil: [ shownPlans := OrderedCollection new ].
	(shownPlans notEmpty and: [ random next < 0.6 ])
		ifTrue: [ | anEntry |
			anEntry := shownPlans removeFirst.
			actions add: 'submit the plan shown earlier ' , anEntry key id.
			operations add: (anEntry value environment runner submit: anEntry key) -> anEntry value.
			^ self ].
	aTarget := self holderTarget.
	aPlan := self planOf: (Dictionary new at: 'settings' put: {self newSettingOf: self randomKey}; yourself) on: aTarget.
	actions add: 'show ' , aPlan id.
	shownPlans add: aPlan -> aTarget
]

{ #category : 'running' }
GtLInvariantChecker >> step [
	| aChoice |
	(isChaotic and: [ random next < 0.3 ]) ifTrue: [ ^ self chaos ].
	random next < 0.12 ifTrue: [ ^ self showOrSubmitShown ].
	random next < 0.05 ifTrue: [ ^ self terminateSubmitter ].
	aChoice := random nextInteger: 100.
	aChoice <= 24 ifTrue: [ ^ self submit ].
	aChoice <= 32 ifTrue: [ ^ self undo ].
	aChoice <= 38 ifTrue: [ ^ self repairWith: [ :anOperation :aTarget | anOperation planAgainOn: aTarget ] named: 'plan again' ].
	aChoice <= 42 ifTrue: [ ^ self acceptAsIs ].
	aChoice <= 46 ifTrue: [ ^ self retry ].
	aChoice <= 53 ifTrue: [ ^ self openGate ].
	aChoice <= 59 ifTrue: [ ^ self cancelOrTerminate ].
	aChoice <= 65 ifTrue: [ ^ self leaseChange ].
	aChoice <= 68 ifTrue: [ ^ self forgetRestore ].
	aChoice <= 72 ifTrue: [ ^ self toggleBlocker ].
	aChoice <= 76 ifTrue: [ ^ self concurrentSubmits ].
	aChoice <= 79 ifTrue: [ ^ self submitFromTheOtherImage ].
	aChoice <= 82 ifTrue: [ ^ self resubmitRefused ].
	aChoice <= 86 ifTrue: [ ^ self runChild ].
	aChoice <= 90 ifTrue: [ ^ self diskFull ].
	aChoice <= 93 ifTrue: [ ^ self factsChange ].
	aChoice <= 96 ifTrue: [ ^ self unknownLease ].
	^ self restart
]

{ #category : 'actions' }
GtLInvariantChecker >> submit [
	| aTarget aRequest aMode theSettings aPlan |
	aTarget := self holderTarget.
	theSettings := (1 to: (random nextInteger: 2))
			collect: [ :each | self newSettingOf: self randomKey ].
	aRequest := Dictionary new
			at: 'settings' put: theSettings asArray;
			yourself.
	aMode := random nextInteger: 16.
	(aMode between: 5 and: 6)
		ifTrue: [ aRequest at: 'fail' put: 'it fails at the end' ].
	(aMode between: 7 and: 8)
		ifTrue: [ aRequest at: 'gateAfter' put: self newGate ].
	aMode = 9
		ifTrue: [ host
				writeJson: Dictionary new
				to: (GtLExampleSettingAction
						blockerIn: 'gt-1'
						key: theSettings last first
						value: theSettings last last) ].
	aMode = 10
		ifTrue: [ aRequest at: 'gateAfter' put: self newGate.
			aRequest at: 'fail' put: 'it fails after its gate' ].
	aMode = 11
		ifTrue: [ aRequest at: 'fail' put: 'it fails after its commit point' ].
	aMode = 12
		ifTrue: [ aRequest
				at: 'spawn'
				put: {'build'.
						random nextInteger: 3} ].
	aMode = 13
		ifTrue: [ aRequest at: 'fail' put: 'it fails in the parent''s journal' ].
	aPlan := self planOf: aRequest on: aTarget.
	aMode = 11 ifTrue: [ aPlan steps first beCommitPoint ].
	aMode = 13 ifTrue: [ aPlan journalsInParent: true ].
	aMode = 14 ifTrue: [ aPlan runningLimitName: 'slots' ].
	actions
		add: 'submit ' , aRequest printString
				, (#('' ' with a commit point' '' ' in the parent''s journal' ' counted')
						at: (aMode - 9 max: 1)
						ifAbsent: [ '' ]).
	operations add: (aTarget environment runner submit: aPlan) -> aTarget
]

{ #category : 'actions' }
GtLInvariantChecker >> submitFromTheOtherImage [
	"I4: an image that does not hold the lease admits nothing, also while it has not noted the new holder yet (lease.lock refuses its started line)."

	| aTarget anOperation |
	aTarget := targets at: 3 - self holderIndex.
	actions add: 'submit in ' , aTarget environment ids vmSession.
	anOperation := aTarget environment runner submit: (self planOf: (Dictionary new at: 'settings' put: {self newSettingOf: 'a'}; yourself) on: aTarget).
	anOperation isRefused ifFalse: [ self violate: 'I4 ' , aTarget environment ids vmSession , ' admitted ' , anOperation id , ' without the lease' ].
	operations add: anOperation -> aTarget
]

{ #category : 'private' }
GtLInvariantChecker >> targetIn: anEnvironment [
	| aTarget |
	aTarget := GtLOperationTarget
			id: 'installation:gt-1'
			environment: anEnvironment
			journal: (self journalNamed: 'gt-1' in: anEnvironment)
			factSource: (GtLOperationExampleFixtures new factSourceIn: anEnvironment).
	aTarget parentJournal: (self journalNamed: 'root' in: anEnvironment).
	^ aTarget
]

{ #category : 'actions' }
GtLInvariantChecker >> terminateSubmitter [
	"A submitter terminated 0 to 3 ms after it began its submit: before, in or after its admission."

	| aTarget aPlan aDelay aSubmitter |
	aTarget := self holderTarget.
	aPlan := self
			planOf: (Dictionary new
					at: 'settings' put: {self newSettingOf: self randomKey};
					yourself)
			on: aTarget.
	aDelay := (random nextInteger: 4) - 1.
	actions
		add: 'terminate the submitter of ' , aPlan id , ' after ' , aDelay printString
				, ' ms'.
	aSubmitter := [ aTarget environment runner submit: aPlan ] newProcess.
	aSubmitter
		priority: 30;
		name: 'GtLInvariantChecker submitter';
		errorHandler: self.
	aSubmitter resume.
	(Delay forMilliseconds: aDelay) wait.
	GtLProcessTerminator terminate: aSubmitter.
	(self waitUpTo: 3000 until: [ aSubmitter isTerminated ])
		ifFalse: [ self violate: 'I6 the submitter did not end' ].
	(aTarget environment runner operationAt: aPlan id)
		ifNotNil: [ :anOperation | operations add: anOperation -> aTarget ]
]

{ #category : 'actions' }
GtLInvariantChecker >> toggleBlocker [
	"A blocker makes setting a key to a value fail, so an undo (or a step) fails until it is removed."

	| aKey aValue aLocation |
	aKey := self keys at: (random nextInteger: 3).
	aValue := (usedValues at: aKey) at: (random nextInteger: (usedValues at: aKey) size).
	aLocation := GtLExampleSettingAction blockerIn: 'gt-1' key: aKey value: aValue.
	(host exists: aLocation)
		ifTrue: [ actions add: 'unblock ' , aKey , ' ' , aValue.
			host deleteTree: aLocation ]
		ifFalse: [ actions add: 'block ' , aKey , ' ' , aValue.
			host writeJson: Dictionary new to: aLocation ]
]

{ #category : 'actions' }
GtLInvariantChecker >> undo [
	"Mostly of an operation that has undo pending, so the Undo is exercised."

	| aTarget theOperations anOperation |
	aTarget := self holderTarget.
	theOperations := (aTarget operations select: [ :each | each plan notNil ])
			select: [ :each | each pendingUndo actions notEmpty ].
	(theOperations isEmpty or: [ random next < 0.2 ])
		ifTrue: [ ^ self
				repairWith: [ :each :aRepairedTarget | each planUndoOn: aRepairedTarget ]
				named: 'undo' ].
	anOperation := theOperations at: (random nextInteger: theOperations size).
	actions add: 'undo (pending) of ' , anOperation id.
	operations
		add: (aTarget environment runner submit: (anOperation planUndoOn: aTarget))
				-> aTarget
]

{ #category : 'checking' }
GtLInvariantChecker >> undoInfoOf: anId in: theInfos [
	^ theInfos
		at: anId
		ifAbsentPut: [ Dictionary new
				at: #recorded put: OrderedCollection new;
				at: #started put: Set new;
				at: #undone put: Set new;
				at: #undoEnded put: Set new;
				yourself ]
]

{ #category : 'actions' }
GtLInvariantChecker >> unknownLease [
	"An image reads lease.lock and cannot tell who holds it; it notes the holder again later."

	| anImage |
	anImage := images at: (random nextInteger: 2).
	actions add: anImage ids vmSession , ' notes an unknown lease'.
	anImage noteLease: GtLLeaseReading unknown.
	lateNotes add: anImage
]

{ #category : 'checking' }
GtLInvariantChecker >> violate: aString [
	violations add: aString
]

{ #category : 'checking' }
GtLInvariantChecker >> violate: aString key: aKey operation: anId [
	(self isWindowKey: aKey operation: anId)
		ifTrue: [ windowViolations add: aString ]
		ifFalse: [ violations add: aString ]
]

{ #category : 'accessing' }
GtLInvariantChecker >> violations [
	^ violations
]

{ #category : 'private' }
GtLInvariantChecker >> waitUpTo: aMilliseconds until: aBlock [
	| aDeadline |
	aDeadline := Time millisecondClockValue + aMilliseconds.
	[ aBlock value ] whileFalse: [
		Time millisecondClockValue > aDeadline ifTrue: [ ^ false ].
		(Delay forMilliseconds: 1) wait ].
	^ true
]

{ #category : 'private' }
GtLInvariantChecker >> waits: anOperation [
	"Ended, or waiting at a closed gate, for TERM in a process it owns, or for a child that waits."

	| aRun anAction |
	anOperation isEnded ifTrue: [ ^ true ].
	aRun := anOperation stepRuns
			detect: [ :each | each eventState = #running ]
			ifNone: [ ^ false ].
	anAction := aRun planStep action.
	(anAction isKindOf: GtLExampleGateAction)
		ifTrue: [ ^ (GtLExampleGateAction isOpen: (anAction at: #gate)) not ].
	(anAction isKindOf: GtLExampleSpawnAction)
		ifTrue: [ ^ anOperation isCancelRequested not ].
	(anAction isKindOf: GtLExampleRunChildAction)
		ifTrue: [ ^ anOperation childOperations notEmpty
				and: [ (anOperation childOperations anySatisfy: [ :each | each isEnded not ])
						and: [ anOperation childOperations allSatisfy: [ :each | self waits: each ] ] ] ].
	^ false
]

{ #category : 'private' }
GtLInvariantChecker >> waitsForTerm: anOperation [
	^ (anOperation stepRuns detect: [ :each | each eventState = #running ] ifNone: [ nil ])
		ifNil: [ false ]
		ifNotNil: [ :aRun | aRun planStep action isKindOf: GtLExampleSpawnAction ]
]

{ #category : 'accessing' }
GtLInvariantChecker >> windowCount [
	"How many lines and setting writes fell in the accepted window."

	^ windowCount
]

{ #category : 'accessing' }
GtLInvariantChecker >> windowViolations [
	^ windowViolations
]

{ #category : 'private' }
GtLInvariantChecker >> workbenchIn: anEnvironment [
	| aTarget |
	aTarget := GtLOperationTarget
			id: 'workbench'
			environment: anEnvironment
			journal: (self journalNamed: 'workbench' in: anEnvironment)
			factSource: GtLBlockFactSource new.
	^ aTarget
]

{ #category : 'checking' }
GtLInvariantChecker >> worldWrite: aStep action: anAction do: aWrite [
	"I4 for the world, in my lock with the write: a setting written by an image that does not hold the lease is in the accepted window when the write policy allowed the start line of its step or undo under that image's lease (the accepted window); otherwise it is a violation."

	self
		critical: [ | aWriter anId anIndex aStart |
			aWrite value.
			aWriter := aStep operation environment ids vmSession.
			aWriter = holder
				ifFalse: [ anId := aStep operation id.
					anIndex := aStep planStep index.
					aStart := shadow reversed
							detect: [ :each | 
								| aLine |
								aLine := each at: #line.
								(aLine at: 'operation' ifAbsent: [ nil ]) = anId
									and: [ (#('stepStarted' 'undoStarted') includes: (aLine at: 'event' ifAbsent: [ nil ]))
											and: [ (aLine at: 'step' ifAbsent: [ nil ]) = anIndex ] ] ]
							ifNone: [ nil ].
					(aStart notNil and: [ (aStart at: #allowedHolder) = aWriter ])
						ifTrue: [ self
								noteWindow: aWriter , ' set ' , (anAction at: #key) , ' to ' , (anAction at: #to) , ' in ' , anId , ' after the lease moved to ' , holder
								operation: anId
								key: (anAction at: #key) ]
						ifFalse: [ self
								violate: 'I4 ' , aWriter , ' set ' , (anAction at: #key) , ' to ' , (anAction at: #to) , ' in ' , anId , ' while ' , holder
										, ' held the lease, '
										, (aStart ifNil: [ 'with no start line' ] ifNotNil: [ 'its start line allowed while ' , ((aStart at: #allowedHolder) ifNil: [ 'nobody' ]) , ' held it' ]) ] ] ]
]

{ #category : 'checking' }
GtLInvariantChecker >> wrote: aDictionary by: aWriter allowedUnder: aLeaseCount in: aJournalName [
	"In my lock, with the bytes: the shadow of the lines in the order they reached the files, and I4 from my lease log."

	shadow
		add: (Dictionary new
				at: #line put: aDictionary;
				at: #writer put: aWriter;
				at: #holder put: holder;
				at: #allowedHolder put: (aLeaseCount ifNotNil: [ leaseLog at: aLeaseCount ]);
				at: #journal put: aJournalName;
				yourself).
	aWriter = holder ifTrue: [ ^ self ].
	(aLeaseCount notNil and: [ (leaseLog at: aLeaseCount) = aWriter ])
		ifTrue: [ ^ self
				noteWindow: aWriter , ' wrote ' , (aDictionary at: 'event' ifAbsent: [ '?' ]) , ' of ' , (aDictionary at: 'operation' ifAbsent: [ '?' ])
						, ' after the lease moved to ' , holder
				operation: (aDictionary at: 'operation' ifAbsent: [ nil ])
				key: nil ].
	self
		violate: 'I4 ' , aWriter , ' wrote ' , (aDictionary at: 'event' ifAbsent: [ '?' ]) , ' of ' , (aDictionary at: 'operation' ifAbsent: [ '?' ]) , ' while '
				, holder , ' held the lease'
]
