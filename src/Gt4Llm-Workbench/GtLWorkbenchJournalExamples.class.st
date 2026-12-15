"
I am the examples of the work session journal: one line per operation start, step end and operation end in journal.jsonl; lines before the folder exists wait, Delete closes it, and a restarted manager rebuilds the same operations with their steps and traces, ended or interrupted.
"
Class {
	#name : 'GtLWorkbenchJournalExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Examples'
}

{ #category : 'examples' }
GtLWorkbenchJournalExamples >> aCrashIsAnObservation [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-13 a change no operation made is journaled once, from the last journaled state; unknown is never its from'>
	| aWorkSession theObservations |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkSession workbench monitor probeAll.
	aWorkSession environment processRunner crash: aWorkSession imageIdentity.
	aWorkSession workbench monitor probeAll.
	aWorkSession workbench monitor probeAll.
	theObservations := aWorkSession journal observations.
	self assert: theObservations size equals: 1.
	self assert: (theObservations first at: 'from') equals: 'running'.
	self assert: (theObservations first at: 'to') equals: 'imageDownAgentAlive'.
	self
		assert: (aWorkSession operations allSatisfy: [ :each | each kindKey notNil ]).
	^ aWorkSession journal
]

{ #category : 'examples - observations' }
GtLWorkbenchJournalExamples >> aCrashWhileNoManagerRanIsJournaled [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-24 the observation baseline is persisted; an image that died while no manager ran is journaled as an observation, marked as unobserved since the baseline, at the first probe of the restarted manager'>
	| aWorkSession aRestarted theObservations |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkSession workbench monitor probeAll.
	self assert: aWorkSession status state key equals: #running.
	aWorkSession workbench lease release.
	aWorkSession environment processRunner crash: aWorkSession imageIdentity.
	aRestarted := GtLWorkbench
			root: aWorkSession workbench layout root
			environment: (aWorkSession environment copy
					vmSessionId: 'vm-restarted';
					yourself).
	self assert: aRestarted lease acquire.
	aRestarted refresh.
	aRestarted monitor
		probeAll;
		probeAll.
	theObservations := ((aRestarted workSessionNamed: aWorkSession name) journal
			readLines select: [ :each | (each at: 'event') = 'observation' ]) asArray.
	self assert: theObservations size equals: 1.
	self assert: (theObservations first at: 'from') equals: 'running'.
	self
		assert: (theObservations first at: 'to')
		equals: (aRestarted workSessionNamed: aWorkSession name) status state key asString.
	self assert: (theObservations first at: 'to') ~= 'running'.
	self assert: (theObservations first at: 'unobservedSince') notNil.
	^ theObservations
]

{ #category : 'examples - readers' }
GtLWorkbenchJournalExamples >> aReaderShowsTheHolderOperationAsRunning [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-3 interrupted means that the writer is gone; a read-only manager refreshed while the lease holder runs Stop image shows it as running in the holder, not as interrupted'>
	| aWorkSession aHolder aSubscriber isDone theSeen aStop |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aHolder := aWorkSession workbench.
	aHolder lease acquire.
	aSubscriber := Object new.
	isDone := false.
	aWorkSession announcer
		when: GtLWorkSessionChanged
		do: [ :anEvent | 
			(isDone not
				and: [ aWorkSession queue current notNil
						and: [ aWorkSession queue current currentStep notNil
								and: [ aWorkSession queue current currentStep label
										= 'Wait until the image process ended' ] ] ])
				ifTrue: [ | aReader |
					isDone := true.
					aReader := GtLWorkbench
							root: aHolder layout root
							environment: (aHolder environment copy
									vmSessionId: 'vm-reader';
									yourself).
					self assert: aReader lease acquire not.
					aReader refresh.
					theSeen := ((aReader workSessionNamed: aWorkSession name) operations
							collect: [ :each | each summary ]) asArray ] ]
		for: aSubscriber.
	aStop := aWorkSession stopImage.
	aWorkSession announcer unsubscribe: aSubscriber.
	self assert: aStop isDone description: [ aStop summary ].
	self assert: theSeen notNil.
	self
		assert: theSeen last
		equals: 'Stop image running in the manager that holds the lease (VM session '
				, aHolder environment vmSessionId , ')'.
	^ theSeen
]

{ #category : 'examples' }
GtLWorkbenchJournalExamples >> aRefusedOperationIsJournaled [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-13 agent-workbench/rule-4 a refused request leaves one journal line with who asked and why; a restarted manager shows it refused, not interrupted'>
	| aWorkSession anOperation aScanned aRestored |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	anOperation := GtLOperationRequester
			value: 'toolbar'
			during: [ aWorkSession stopImage ].
	self assert: anOperation isRefused.
	self
		assert: (aWorkSession journal readLines last at: 'event')
		equals: 'operationRefused'.
	aScanned := self restartedManagerOf: aWorkSession.
	aRestored := aScanned operations detect: [ :each | each id = anOperation id ].
	self assert: aRestored isRefused.
	self assert: aRestored requestedBy equals: 'toolbar'.
	self assert: aRestored summary equals: anOperation summary.
	^ aRestored
]

{ #category : 'examples' }
GtLWorkbenchJournalExamples >> aStartImageIsNotAlsoAnObservation [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-13 an operation''s own change of state is not an observation; the state it left is the baseline'>
	| aWorkSession |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aWorkSession workbench monitor probeAll.
	self assert: aWorkSession startImage isDone.
	aWorkSession workbench monitor probeAll.
	self assert: aWorkSession status state equals: GtLWorkSessionState running.
	self assert: aWorkSession journal observations isEmpty.
	^ aWorkSession journal
]

{ #category : 'examples' }
GtLWorkbenchJournalExamples >> aTornLastLineIsAProblemLine [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-13 agent-workbench/rule-5 a torn last line is a problem line; the lines before it are read'>
	| aJournal aCount |
	aJournal := GtLWorkbenchExamples new createdWorkSession journal.
	aCount := aJournal readLines size.
	aJournal file
		writeStreamDo: [ :aStream | 
			aStream
				setToEnd;
				nextPutAll: '{"event":"stepEn' ].
	self assert: aJournal readLines size equals: aCount.
	self assert: aJournal problems size equals: 1.
	self assert: (aJournal problems first includesSubstring: 'does not parse').
	^ aJournal
]

{ #category : 'examples' }
GtLWorkbenchJournalExamples >> anOperationCutByAQuitIsInterrupted [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-13 agent-workbench/rule-9 an operation without its end line was cut when its manager ended; it is interrupted at the first step that did not end'>
	| aWorkSession aFile theLines aScanned anOperation |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aFile := aWorkSession journal file.
	theLines := aFile contents lines.
	aFile
		ensureDelete;
		writeStreamDo: [ :aStream | 
			(theLines
				first: (theLines findLast: [ :each | each includesSubstring: '"stepEnded"' ]) - 1)
				do: [ :each | 
					aStream
						nextPutAll: each;
						lf ] ].
	aScanned := self restartedManagerOf: aWorkSession.
	anOperation := aScanned operations last.
	self assert: anOperation kindKey equals: #stopImage.
	self assert: anOperation isInterrupted.
	self
		assert: anOperation summary
		equals: 'Stop image interrupted at Wait until the image process ended'.
	self assert: anOperation steps first isDone.
	^ anOperation
]

{ #category : 'examples' }
GtLWorkbenchJournalExamples >> anOperationKeepsWhoAskedForIt [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-13 agent-workbench/client-9.2 the journal says who asked for an operation: the toolbar, an MCP tool, the API'>
	| aWorkSession anOperation aLine |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	anOperation := GtLOperationRequester
			value: 'toolbar'
			during: [ aWorkSession stopAgent ].
	self assert: anOperation requestedBy equals: 'toolbar'.
	aLine := aWorkSession journal readLines
			detect: [ :each | 
				(each at: 'operation') = anOperation id
					and: [ (each at: 'event') = 'operationStarted' ] ].
	self assert: (aLine at: 'requestedBy') equals: 'toolbar'.
	self
		assert: (aWorkSession operations detect: [ :each | each kindKey = #create ]) requestedBy
		equals: 'API'.
	^ anOperation
]

{ #category : 'examples' }
GtLWorkbenchJournalExamples >> appendAfterATornLineKeepsTheNewLine [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-23 a torn last line of journal.jsonl, left by a manager killed while writing, is one problem line; the next operation starts on a line of its own, so its start line with its plan and requester reads back'>
	| aWorkSession aJournal aStart theProblems theStartLines |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aJournal := aWorkSession journal.
	aJournal file
		writeStreamDo: [ :aStream | 
			aStream
				setToEnd;
				nextPutAll: '{"event":"stepEnded","operation":"x' ].
	aStart := aWorkSession startImage.
	self assert: aStart isDone description: [ aStart summary ].
	theProblems := aJournal problems asArray.
	self assert: theProblems size equals: 1.
	self
		assert: (theProblems first endsWith: '{"event":"stepEnded","operation":"x').
	theStartLines := aJournal readLines
			select: [ :each | 
				(each at: 'event' ifAbsent: [ nil ]) = 'operationStarted'
					and: [ (each at: 'operation' ifAbsent: [ nil ]) = aStart id ] ].
	self assert: theStartLines size equals: 1.
	^ aJournal
]

{ #category : 'examples' }
GtLWorkbenchJournalExamples >> createJournalsItsStepsBeforeTheFolderExisted [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-13 the lines of Create before the folder existed wait in memory and are written once the step that creates the folder ran'>
	| aWorkSession theLines |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	theLines := aWorkSession journal readLines.
	self assert: (theLines first at: 'event') equals: 'operationStarted'.
	self assert: (theLines first at: 'plan') size equals: 17.
	self
		assert: (((theLines at: 2) at: 'step') at: 'label')
		equals: 'Check the requested ports'.
	self assert: ((theLines at: 19) at: 'event') equals: 'operationEnded'.
	self assert: (theLines last at: 'event') equals: 'baseline'.
	self assert: theLines size equals: 20.
	self assert: aWorkSession journal pendingLines isEmpty.
	^ aWorkSession journal
]

{ #category : 'examples' }
GtLWorkbenchJournalExamples >> deleteNeverRecreatesTheSessionFolder [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-14 agent-workbench/rule-13 Delete closes the journal at its commit point; the steps after it write no line and never recreate the folder'>
	| aWorkSession aDirectory |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aDirectory := aWorkSession directory.
	self assert: aWorkSession delete isDone.
	self assert: aDirectory exists not.
	self assert: aWorkSession journal isClosed.
	aWorkSession journal
		append: (Dictionary new
				at: 'event' put: 'late';
				yourself).
	self assert: aDirectory exists not.
	self assert: (aWorkSession workbench workSessions includes: aWorkSession) not.
	^ aWorkSession journal
]

{ #category : 'examples' }
GtLWorkbenchJournalExamples >> lastOutcomeSurvivesAManagerRestart [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-13 agent-workbench/rule-9 lastOutcome stays persisted: the descriptor has the summary of the last operation that ended, so a restarted manager shows it'>
	| aWorkSession aScanned |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	self assert: aWorkSession lastOutcome equals: 'Stop image done'.
	self
		assert: (aWorkSession descriptorOnDisk lastOutcome at: 'summary')
		equals: 'Stop image done'.
	aScanned := self restartedManagerOf: aWorkSession.
	self assert: aScanned lastOutcome equals: 'Stop image done'.
	^ aScanned
]

{ #category : 'examples' }
GtLWorkbenchJournalExamples >> operationEndIsJournaledAsAnOutcome [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-1.3 an operation ends with an outcome object, its kind, reason and step; the operationEnded line keeps it, and a restarted manager rebuilds the operation from it'>
	| aWorkSession aStop anEndLine aRestored rewriteEndLine |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aStop := aWorkSession stopAgent.
	self assert: aStop isDone.
	aWorkSession journal flush.
	anEndLine := aWorkSession journal readLines reversed
			detect: [ :each | (each at: 'event') = 'operationEnded' ].
	self assert: ((anEndLine at: 'outcome') at: 'kind') equals: 'done'.
	self
		assert: aWorkSession journal operations last outcome printString
		equals: aStop outcome printString.
	rewriteEndLine := [ :aBlock | 
		| theLines |
		theLines := aWorkSession journal readLines
				collect: [ :each | 
					(each at: 'event') = 'operationEnded'
						ifTrue: [ aBlock value: each copy ]
						ifFalse: [ each ] ].
		aWorkSession journal file
			ensureDelete;
			writeStreamDo: [ :aStream | 
				theLines
					do: [ :each | 
						aStream
							nextPutAll: (STONJSON toString: each);
							lf ] ].
		aWorkSession journal operations detect: [ :each | each kindKey = #stopAgent ] ].
	aRestored := rewriteEndLine
			value: [ :aLine | 
				#('state' 'failure' 'result')
					do: [ :aKey | aLine removeKey: aKey ifAbsent: [ nil ] ].
				aLine
					at: 'outcome'
						put: {'kind' -> 'failed'.
								'reason' -> 'port 8300 is taken'} asDictionary;
					yourself ].
	self assert: aRestored isFailed.
	self
		assert: aRestored summary
		equals: aStop label , ' failed: port 8300 is taken'.
	^ aRestored
]

{ #category : 'examples' }
GtLWorkbenchJournalExamples >> operationsSurviveAManagerRestart [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-13 agent-workbench/client-11.1 a restarted manager reads the journal back into the same operations, with their steps, times and trace entries, and lists each operation once'>
	| aWorkSession aScanned theOriginal theRead aCreate |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aScanned := self restartedManagerOf: aWorkSession.
	theOriginal := aWorkSession queue history
			select: [ :each | each isRefused not ].
	theRead := aScanned operations.
	self
		assert: (theRead collect: [ :each | each id ]) asArray
		equals: (theOriginal collect: [ :each | each id ]) asArray.
	aCreate := theRead first.
	self assert: aCreate kindKey equals: #create.
	self assert: aCreate isDone.
	self assert: aCreate steps size equals: 17.
	self
		assert: (aCreate steps collect: [ :each | each record entries size ]) asArray
		equals: (theOriginal first steps collect: [ :each | each record entries size ]) asArray.
	self
		assert: (aCreate steps allSatisfy: [ :each | each record startedAt notNil ]).
	self assert: aCreate summary equals: 'Create done'.
	self assert: aCreate requestedBy equals: 'API'.
	^ aScanned
]

{ #category : 'examples' }
GtLWorkbenchJournalExamples >> restartedManagerOf: aWorkSession [
	"A second manager on the same root, in another VM session."

	| aWorkbench |
	aWorkbench := GtLWorkbench
			root: aWorkSession workbench layout root
			environment: (aWorkSession environment copy
					vmSessionId: 'vm-restarted';
					yourself).
	aWorkbench refresh.
	^ aWorkbench workSessionNamed: aWorkSession name
]

{ #category : 'examples' }
GtLWorkbenchJournalExamples >> restartedManagerReadsThePlanWithItsIntents [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-13 agent-workbench/rule-14 the journal keeps the plan as it was shown: a restarted manager reads each step''s intent and its guard or commit point'>
	| aWorkSession aScanned theOriginal theRead |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aScanned := self restartedManagerOf: aWorkSession.
	theOriginal := (aWorkSession queue history
			detect: [ :each | each kindKey = #create ]) steps.
	theRead := (aScanned operations detect: [ :each | each kindKey = #create ])
			steps.
	self assert: (theOriginal anySatisfy: [ :each | each intent notNil ]).
	self
		assert: (theRead collect: [ :each | each intent ]) asArray
		equals: (theOriginal collect: [ :each | each intent ]) asArray.
	self
		assert: (theRead collect: [ :each | each marker ]) asArray
		equals: (theOriginal collect: [ :each | each marker ]) asArray.
	self assert: (theRead anySatisfy: [ :each | each isCommitPoint ]).
	self assert: (theRead anySatisfy: [ :each | each isGuard ]).
	^ aScanned
]

{ #category : 'examples' }
GtLWorkbenchJournalExamples >> restartedManagerSeesAnImageWithAStaleStatusFileRunning [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-9 a status file written by another VM (a dead process a snapshot heartbeat named) does not keep a live image Starting: a restarted manager verifies the image''s control channel and shows it Running'>
	| aWorkSession aStatus aScanned |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aStatus := GtLImageStatus readFromDirectory: aWorkSession directory.
	aStatus
		identity: ((GtLProcessIdentity pid: 59548 startTime: 'Wed Dec  2 03:00:00 2026')
				vmSessionId: 'vm-of-the-saved-image';
				yourself).
	aStatus writeToDirectory: aWorkSession directory.
	aScanned := self restartedManagerOf: aWorkSession.
	aScanned workbench monitor probe: aScanned.
	self
		assert: aScanned status state ~= #starting
		description: [ aScanned status printString ].
	self assert: aScanned status state equals: aWorkSession status state.
	self assert: aScanned controlChannel isVerified.
	^ aScanned
]

{ #category : 'examples' }
GtLWorkbenchJournalExamples >> workbenchJournalShowsEveryWorkSessionNewestFirst [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-3.7 the workbench has one journal view with the lines of all its work sessions, each with its work session, newest first (the last line of the file first among lines of the same time)'>
	| aWorkSession aWorkbench theLines aView |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aWorkbench := aWorkSession workbench.
	theLines := aWorkbench journalLines.
	self assert: theLines notEmpty.
	self
		assert: theLines size
		equals: (aWorkbench workSessions
				inject: 0
				into: [ :aSum :each | aSum + each journal readLines size ]).
	self
		assert: (theLines
				allSatisfy: [ :each | aWorkbench workSessions anySatisfy: [ :aSession | aSession name = each key ] ]).
	self
		assert: (theLines
				overlappingPairsCollect: [ :a :b | 
					(aWorkbench timeOfJournalLine: a value)
						>= (aWorkbench timeOfJournalLine: b value) ]) asSet asArray
		equals: #(true).
	self assert: theLines first value equals: aWorkSession journal readLines last.
	self
		assert: (theLines anySatisfy: [ :each | (each value at: 'event') = 'operationEnded' ]).
	aView := aWorkbench gtJournalFor: GtPhlowEmptyView new.
	self
		assert: (aView columns collect: [ :each | each title asString ]) asArray
		equals: #('Time' 'Work session' 'Event' 'Operation' 'What').
	^ aView
]
