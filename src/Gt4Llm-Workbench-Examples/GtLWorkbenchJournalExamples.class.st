"
I test the journals of a workbench: what an operation writes to `journal.jsonl`, and what a restarted workbench image reads back.

Each work session's target journals in `journal.jsonl` of its folder, the workbench target at the root ({{gtClass:GtLJournal}}, one line per operation start, step end and operation end, and lines of no operation such as an observed crash). A restart is a second workbench on the same root in another VM session. The examples run on a memory workbench with fakes and cover:
- Create journals its whole plan in the workbench target's journal until the folder exists ({{gtMethod:GtLWorkbenchJournalExamples>>#createJournalsInTheWorkbenchTargetsJournalWithItsWholePlan}})
- Delete closes the journal and never makes the folder again ({{gtMethod:GtLWorkbenchJournalExamples>>#deleteNeverRecreatesTheSessionFolder}})
- after a restart the same operations read back with their plans, steps, traces and outcomes, and one cut by a quit reads interrupted ({{gtMethod:GtLWorkbenchJournalExamples>>#operationsSurviveAWorkbenchImageRestart}})
- a read-only workbench image shows the lease holder's running operation as running, not interrupted ({{gtMethod:GtLWorkbenchJournalExamples>>#aReaderShowsTheHolderOperationAsRunning}})
- a crash is journaled once as an observation, also one while no workbench image ran, and an operation's own change of state is not one ({{gtMethod:GtLWorkbenchJournalExamples>>#aCrashWhileNoWorkbenchImageRanIsJournaled}})
- a torn or unreadable line, or one that cannot be written, is a problem, and the lines after it are kept ({{gtMethod:GtLWorkbenchJournalExamples>>#appendAfterATornLineKeepsTheNewLine}})
- an unreadable workbench journal refuses a Delete and is a problem in its Journal view ({{gtMethod:GtLWorkbenchJournalExamples>>#anUnreadableWorkbenchJournalRefusesTheDeleteAndIsAProblemInItsJournalView}})
- the workbench's Journal view lists the lines of all work sessions, newest first ({{gtMethod:GtLWorkbench>>#journalRows}}, {{gtMethod:GtLWorkbenchJournalExamples>>#workbenchJournalShowsEveryWorkSessionNewestFirst}})

{{gtExample:GtLWorkbenchJournalExamples>>#anOperationCutByAQuitIsInterrupted|codeExpanded=false|previewExpanded=true|previewHeight=250}}
"
Class {
	#name : 'GtLWorkbenchJournalExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-Operations',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Operations'
}

{ #category : 'examples - observations' }
GtLWorkbenchJournalExamples >> aBadObservedLineIsLeftOutAndTheProbesGoOn [
	"A baseline or an observation line of another shape (data that is not an object, a state that is not a string) is not an observed state: the first probe after an image start compares with the last line that is one, so the monitor's probes go on and the change is journaled from that state."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.3 a baseline or observation line of another shape is a problem of the reader, and the probes go on'>
	| aWorkSession aWorkbench aTime theObservations aData |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkbench := aWorkSession workbench.
	aWorkbench monitor probeAll.
	self assert: aWorkSession stateLines baseline equals: #running.
	aTime := DateAndTime now printString.
	aWorkSession journalFile
		binaryWriteStreamDo: [ :s | 
			s setToEnd.
			{'{"data":{"state":5},"event":"baseline","operation":null,"seq":null,"step":null,"time":"'
					, aTime , '"}'.
				'{"data":[],"event":"observation","operation":null,"seq":null,"step":null,"time":"'
					, aTime , '"}'.
				'{"data":5,"event":"baseline","operation":null,"seq":null,"step":null,"time":"'
					, aTime , '"}'}
				do: [ :each | 
					s
						nextPutAll: each utf8Encoded;
						nextPut: 10 ] ].
	aWorkSession environment host processes crash: aWorkSession imageIdentity.
	GtLWorkbenchBridgeExamples new restartTheImageOf: aWorkbench.
	aWorkbench monitor
		probeAll;
		probeAll.
	self
		assert: (aWorkbench monitor errors collect: [ :each | each printString ]) asArray
		equals: #().
	theObservations := aWorkSession observations asArray.
	self assert: theObservations size equals: 1.
	aData := theObservations first at: 'data'.
	self assert: (aData at: 'from') equals: 'running'.
	self assert: (aData at: 'unobservedSince') notNil.
	^ theObservations first
]

{ #category : 'examples - observations' }
GtLWorkbenchJournalExamples >> aBaselineOfANewerFormatIsNoObservedStateAndATimeOfAnotherTypeIsNoTime [
	"A baseline that the journal's reader leaves out (a line of a newer format) is no observed state, even with a state that is a string. A baseline it reads whose time is not a string is an observed state, but its time is no time since which the state was unobserved."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.3 a baseline or observation line of another shape is a problem of the reader, and the probes go on'>
	| aWorkSession aWorkbench aTime theObservations aData |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkbench := aWorkSession workbench.
	aWorkbench monitor probeAll.
	self assert: aWorkSession stateLines baseline equals: #running.
	aTime := DateAndTime now printString.
	aWorkSession journalFile
		binaryWriteStreamDo: [ :s | 
			s setToEnd.
			{'{"data":{"state":"running"},"event":"baseline","operation":null,"seq":null,"step":null,"time":5}'.
				'{"data":{"state":"stopping"},"event":"baseline","operation":null,"seq":null,"step":null,"time":"'
					, aTime , '","version":99}'}
				do: [ :each | 
					s
						nextPutAll: each utf8Encoded;
						nextPut: 10 ] ].
	aWorkSession environment host processes crash: aWorkSession imageIdentity.
	GtLWorkbenchBridgeExamples new restartTheImageOf: aWorkbench.
	aWorkbench monitor
		probeAll;
		probeAll.
	self
		assert: (aWorkbench monitor errors collect: [ :each | each printString ]) asArray
		equals: #().
	theObservations := aWorkSession observations asArray.
	self assert: theObservations size equals: 1.
	aData := theObservations first at: 'data'.
	self assert: (aData at: 'from') equals: 'running'.
	self assert: (aData at: 'unobservedSince' ifAbsent: [ nil ]) isNil.
	^ theObservations first
]

{ #category : 'examples' }
GtLWorkbenchJournalExamples >> aCrashIsAnObservation [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-13 a change no operation made is journaled once, from the last journaled state; unknown is never its from'>
	| aWorkSession theObservations |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkSession workbench monitor probeAll.
	aWorkSession environment host processes crash: aWorkSession imageIdentity.
	aWorkSession workbench monitor probeAll.
	aWorkSession workbench monitor probeAll.
	theObservations := aWorkSession observations.
	self assert: theObservations size equals: 1.
	self assert: ((theObservations first at: 'data') at: 'from') equals: 'running'.
	self assert: ((theObservations first at: 'data') at: 'to') equals: 'imageDownAgentAlive'.
	self assert: (theObservations first at: 'operation') isNil.
	self
		assert: (aWorkSession operations allSatisfy: [ :each | each kindKey notNil ]).
	^ aWorkSession journal
]

{ #category : 'examples - observations' }
GtLWorkbenchJournalExamples >> aCrashWhileNoWorkbenchImageRanIsJournaled [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-24 the observation baseline is persisted; an image that died while no workbench image ran is journaled as an observation, marked as unobserved since the baseline, at the first probe of the restarted workbench image'>
	| aWorkSession aRestarted theObservations aData |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkSession workbench monitor probeAll.
	self assert: aWorkSession status state key equals: #running.
	aWorkSession workbench lease release.
	aWorkSession environment host processes crash: aWorkSession imageIdentity.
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
	theObservations := (aRestarted workSessionNamed: aWorkSession name) observations asArray.
	self assert: theObservations size equals: 1.
	aData := theObservations first at: 'data'.
	self assert: (aData at: 'from') equals: 'running'.
	self
		assert: (aData at: 'to')
		equals: (aRestarted workSessionNamed: aWorkSession name) status state key asString.
	self assert: (aData at: 'to') ~= 'running'.
	self assert: (aData at: 'unobservedSince') notNil.
	self assert: (aData at: 'vmSession') equals: 'vm-restarted'.
	^ theObservations
]

{ #category : 'examples - observations' }
GtLWorkbenchJournalExamples >> aCrashWhileTheWorkbenchImageWasSavedIsJournaledAsUnobserved [
	"A workbench image is saved while its work session's image runs, and that image dies before the snapshot starts again. The first probe after the image start compares with the journal's baseline, not with the state kept in the snapshot, so the change is marked as unobserved since that baseline."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-24 the observation baseline is persisted; an image that died while no workbench image ran is journaled as an observation, marked as unobserved since the baseline, at the first probe of the restarted workbench image'>
	| aWorkSession aWorkbench theObservations aData |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkbench := aWorkSession workbench.
	aWorkbench monitor probeAll.
	self assert: aWorkSession status state key equals: #running.
	self assert: aWorkSession stateLines baseline equals: #running.
	aWorkSession environment host processes crash: aWorkSession imageIdentity.
	GtLWorkbenchBridgeExamples new restartTheImageOf: aWorkbench.
	aWorkbench monitor
		probeAll;
		probeAll.
	theObservations := aWorkSession observations asArray.
	self assert: theObservations size equals: 1.
	aData := theObservations first at: 'data'.
	self assert: (aData at: 'from') equals: 'running'.
	self assert: (aData at: 'unobservedSince') notNil.
	^ theObservations first
]

{ #category : 'examples' }
GtLWorkbenchJournalExamples >> aReadBackOperationIsToldAtOnceWhenItEndedAndRefusedWhenInterrupted [
	"After a restart a script may wait for an operation it reads back: one that ended answers at once, whenEnded: and waitWithin: alike; one that was interrupted has no end and never gets one in this image, so a wait for it is refused with why, while it offers its repairs and its outcome says interrupted."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.7 agent-workbench/rule-13 a work-session operation read back after a restart answers a wait at once when it ended, and refuses it at once with the reason when it was interrupted'>
	| aCreate theTold anInterrupted aRefusal |
	aCreate := self operationsSurviveAWorkbenchImageRestart operations first.
	theTold := OrderedCollection new.
	aCreate whenEnded: [ :anOperation | theTold add: anOperation ].
	self assert: theTold asArray equals: {aCreate}.
	self assert: (aCreate waitWithin: 1 second) kind equals: #done.
	anInterrupted := self anOperationCutByAQuitIsInterrupted.
	aRefusal := [ anInterrupted waitWithin: 1 second.
		nil ] on: GtLWaitFailed do: [ :anError | anError return: anError ].
	self
		assert: aRefusal messageText
		equals: anInterrupted label
				, ' was read back from the journal and does not run in this image: it cannot be waited for here'.
	self assert: anInterrupted isEnded not.
	self assert: anInterrupted isRepairable.
	self assert: anInterrupted outcome kind equals: #interrupted.
	^ aCreate
]

{ #category : 'examples - readers' }
GtLWorkbenchJournalExamples >> aReaderShowsTheHolderOperationAsRunning [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-3 interrupted means that the writer is gone; a read-only workbench image refreshed while the lease holder runs Stop image shows it as running in the holder, not as interrupted'>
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
		equals: 'Stop image running in the workbench image that holds the lease (VM session '
				, aHolder environment vmSessionId , ')'.
	^ theSeen
]

{ #category : 'examples' }
GtLWorkbenchJournalExamples >> aRefusedOperationIsJournaled [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-13 agent-workbench/rule-4 a refused request leaves one journal line with who asked and why; a restarted workbench image shows it refused, not interrupted'>
	| aWorkSession anOperation aScanned aRestored aLine |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	anOperation := GtLOperationRequester
			value: 'toolbar'
			during: [ aWorkSession stopImage ].
	self assert: anOperation isRefused.
	aLine := aWorkSession journal lines last.
	self assert: (aLine at: 'event') equals: 'refused'.
	self assert: ((aLine at: 'data') at: 'requester') equals: 'toolbar'.
	aScanned := self restartedWorkbenchImageOf: aWorkSession.
	aRestored := aScanned operations detect: [ :each | each plan id = anOperation id ].
	self assert: aRestored isRefused.
	self assert: aRestored requestedBy equals: 'toolbar'.
	self assert: aRestored summary equals: anOperation summary.
	^ aRestored
]

{ #category : 'examples' }
GtLWorkbenchJournalExamples >> aRotationKeepsTheLinesOfAWorkSessionOperationWithoutItsEnd [
	"A rotation reads the operations of the old lines without their journal, so it cannot tell one that still runs from one that was interrupted: a work session's operation without its end line keeps every line, as the core's does (GtLOperation>>#isEnded)."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.3 a rotation keeps the lines of what did not end, also of a work session''s operation'>
	| aJournal theLines theCut anId theKept |
	aJournal := GtLWorkbenchExamples new stoppedWorkSession journal.
	theLines := aJournal file contents lines.
	theCut := theLines
			first: (theLines findLast: [ :each | each includesSubstring: '"event":"stepEnded"' ])
					- 1.
	aJournal file
		ensureDelete;
		writeStreamDo: [ :aStream | 
			theCut
				do: [ :each | 
					aStream
						nextPutAll: each;
						lf ] ].
	anId := (GtLJson read: theCut last) at: 'operation'.
	theKept := aJournal linesToCarryFrom: aJournal file recent: ByteArray new.
	self
		assert: (theKept collect: [ :each | each utf8Decoded ]) asArray
		equals: (theCut select: [ :each | each includesSubstring: anId ]) asArray.
	^ theKept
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
	self assert: aWorkSession observations isEmpty.
	^ aWorkSession journal
]

{ #category : 'examples' }
GtLWorkbenchJournalExamples >> aTornLastLineIsAProblemLine [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-13 agent-workbench/rule-5 a torn last line is a problem line; the lines before it are read'>
	| aJournal aCount |
	aJournal := GtLWorkbenchExamples new createdWorkSession journal.
	aCount := aJournal lines size.
	self assert: aCount > 0.
	aJournal file
		writeStreamDo: [ :aStream | 
			aStream
				setToEnd;
				nextPutAll: '{"event":"stepEn' ].
	self assert: aJournal lines size equals: aCount.
	self assert: aJournal problems size equals: 1.
	self assert: (aJournal problems first includesSubstring: 'is not JSON').
	^ aJournal
]

{ #category : 'examples' }
GtLWorkbenchJournalExamples >> anInterruptedOperationReadBackOffersNoCancel [
	"An operation read back from the journal does not run in this image, so its progress offers no Cancel, also when it was interrupted and has no end: only its repairs act on it."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-13 an interrupted operation read back after a restart shows its progress without a Cancel button'>
	| anInterrupted anElement |
	anInterrupted := self anOperationCutByAQuitIsInterrupted.
	self assert: anInterrupted isEnded not.
	anElement := GtLOperationProgressElement new operation: anInterrupted.
	self assert: (anElement query // #'progress-operation') all size equals: 1.
	self assert: (anElement query // #cancel) all isEmpty.
	^ anElement
]

{ #category : 'examples' }
GtLWorkbenchJournalExamples >> anOperationCutByAQuitIsInterrupted [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-13 agent-workbench/rule-9 an operation without its end line was cut when its workbench image ended; it is interrupted at the first step that did not end'>
	| aWorkSession aFile theLines aScanned anOperation |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aFile := aWorkSession journal file.
	theLines := aFile contents lines.
	aFile
		ensureDelete;
		writeStreamDo: [ :aStream | 
			(theLines
				first: (theLines findLast: [ :each | each includesSubstring: '"event":"stepEnded"' ]) - 1)
				do: [ :each | 
					aStream
						nextPutAll: each;
						lf ] ].
	aScanned := self restartedWorkbenchImageOf: aWorkSession.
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
	aLine := aWorkSession journal lines
			detect: [ :each | 
				(each at: 'operation') = anOperation id
					and: [ (each at: 'event') = 'started' ] ].
	self assert: ((aLine at: 'data') at: 'requester') equals: 'toolbar'.
	self
		assert: (aWorkSession operations detect: [ :each | each kindKey = #create ]) requestedBy
		equals: 'API'.
	^ anOperation
]

{ #category : 'examples' }
GtLWorkbenchJournalExamples >> anOperationThatIsNotPreviewedJournalsItsWholePlan [
	"A Stop image is submitted without a preview: its steps are built when it is submitted, before the runner admits it, so its started line journals its whole plan, every step with its label."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-13 Create journals in the workbench target''s journal with its whole plan; the work session''s journal starts once its folder exists'>
	| aWorkSession aStop aStarted theSteps |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aStop := aWorkSession stopImage.
	self assert: aStop isDone.
	aStarted := aWorkSession journal lines
			detect: [ :each | (each at: 'operation' ifAbsent: [ nil ]) = aStop id and: [ (each at: 'event') = 'started' ] ].
	theSteps := ((aStarted at: 'data') at: 'plan') at: 'steps'.
	self assert: theSteps size equals: aStop steps size.
	self assert: theSteps size equals: 2.
	self
		assert: (theSteps collect: [ :each | each at: 'label' ]) asArray
		equals: (aStop steps collect: [ :each | each label ]) asArray.
	^ aStarted
]

{ #category : 'examples - readers' }
GtLWorkbenchJournalExamples >> anUnreadableWorkbenchJournalRefusesTheDeleteAndIsAProblemInItsJournalView [
	"Delete journals in the workbench target's journal. While that journal cannot be read (here it is a folder), the work session's target cannot restore, so the Delete is refused and nothing is deleted; the workbench's Journal view shows the problem first, and its row opens the journal."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.1 a journal that cannot be read refuses the plans of its target until it reads, and is a problem shown in the workbench''s Journal view, whose row opens the journal'>
	| aWorkSession aWorkbench anOperation theRows |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aWorkbench := aWorkSession workbench.
	aWorkbench layout journalFile
		ensureDelete;
		ensureCreateDirectory.
	aWorkSession operationTarget forgetRestore.
	anOperation := (aWorkSession menuItems detect: [ :each | each key = #delete ])
			plan
			requestedBy: 'actions menu';
			yourself.
	aWorkSession queue submit: anOperation.
	self assert: anOperation isRefused.
	self assert: (anOperation refusalReason includesSubstring: 'cannot be read').
	self assert: (aWorkbench workSessions includes: aWorkSession).
	self assert: aWorkSession directory exists.
	theRows := aWorkbench journalRows.
	self
		assert: (theRows
				anySatisfy: [ :each | 
					each workSessionName = 'workbench journal'
						and: [ (each whatText includesSubstring: 'cannot be read')
								and: [ each objectToOpen == aWorkbench journal ] ] ]).
	^ theRows
]

{ #category : 'examples' }
GtLWorkbenchJournalExamples >> appendAfterATornLineKeepsTheNewLine [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-23 a torn last line of journal.jsonl, left by a workbench image killed while writing, is one problem line; the next operation starts on a line of its own, so its started line with its plan and requester reads back'>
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
	self assert: (theProblems first includesSubstring: 'is not JSON').
	theStartLines := aJournal lines
			select: [ :each | 
				(each at: 'event' ifAbsent: [ nil ]) = 'started'
					and: [ (each at: 'operation' ifAbsent: [ nil ]) = aStart id ] ].
	self assert: theStartLines size equals: 1.
	self assert: ((theStartLines first at: 'data') at: 'plan') notNil.
	^ aJournal
]

{ #category : 'examples' }
GtLWorkbenchJournalExamples >> createJournalsInTheWorkbenchTargetsJournalWithItsWholePlan [
	"Create makes the work session's folder, so it journals in the workbench target's journal (the root's journal.jsonl); its started line journals its whole plan (built by its preview; anOperationThatIsNotPreviewedJournalsItsWholePlan shows it for a plan built at submit). The work session's own journal begins once its folder exists, with the baseline of the state Create left."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-13 Create journals in the workbench target''s journal with its whole plan; the work session''s journal starts once its folder exists'>
	| aWorkSession theRootLines aStarted theLines |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	theRootLines := aWorkSession workbench journal lines
			select: [ :each | (each at: 'operation' ifAbsent: [ nil ]) notNil ].
	aStarted := theRootLines detect: [ :each | (each at: 'event') = 'started' ].
	self assert: (((aStarted at: 'data') at: 'plan') at: 'kind') equals: 'create'.
	self assert: (((aStarted at: 'data') at: 'plan') at: 'steps') size equals: 18.
	self
		assert: ((((aStarted at: 'data') at: 'plan') at: 'steps') first at: 'label')
		equals: 'Check the requested ports'.
	self assert: (theRootLines last at: 'event') equals: 'ended'.
	self
		assert: ((theRootLines last at: 'data') at: 'targetId')
		equals: aWorkSession id.
	theLines := aWorkSession journal lines.
	self
		assert: (theLines
				noneSatisfy: [ :each | (each at: 'operation' ifAbsent: [ nil ]) = (aStarted at: 'operation') ]).
	self assert: (theLines last at: 'event') equals: 'baseline'.
	^ aWorkSession workbench journal
]

{ #category : 'examples' }
GtLWorkbenchJournalExamples >> deleteNeverRecreatesTheSessionFolder [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-14 agent-workbench/rule-13 Delete closes the journal at its commit point; the steps after it write no line and never recreate the folder'>
	| aWorkSession aDirectory aRefusal |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aDirectory := aWorkSession directory.
	self assert: aWorkSession delete isDone.
	self assert: aDirectory exists not.
	aRefusal := [ aWorkSession journal
			appendOther: 'baseline'
			time: DateAndTime now
			data: Dictionary new.
		nil ]
			on: GtLJournalUnavailable
			do: [ :anError | anError return: anError messageText ].
	self
		assert: aRefusal
		equals: 'its target was deleted: the journal is never written again'.
	self assert: aDirectory exists not.
	self assert: (aWorkSession workbench workSessions includes: aWorkSession) not.
	^ aWorkSession journal
]

{ #category : 'examples' }
GtLWorkbenchJournalExamples >> journalIsReadAgainOnlyAfterItsFileChanged [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-14.5 the status of a work session reads its journal file again only after the file changed, so views that ask for it often do not parse it each time'>
	| aWorkSession aTarget theReadings theOperations |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aTarget := aWorkSession operationTarget.
	theReadings := aTarget readings.
	theOperations := aWorkSession operations.
	self assert: theOperations notEmpty.
	self assert: aTarget readings == theReadings.
	aWorkSession journal file
		writeStreamDo: [ :aStream | 
			aStream
				setToEnd;
				lf ].
	self assert: aTarget readings ~~ theReadings.
	self
		assert: (aWorkSession operations collect: [ :each | each id ])
		equals: (theOperations collect: [ :each | each id ]).
	^ aWorkSession journal
]

{ #category : 'examples' }
GtLWorkbenchJournalExamples >> jsonValueThatIsNotAnObjectIsAProblemLine [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.1 a line of a journal that is JSON but not an object is a problem that says so, apart from a line that does not parse'>
	| aFile aJournal aReading |
	aFile := FileSystem memory / 'journal.jsonl'.
	aFile
		writeStreamDo: [ :aStream | 
			aStream
				nextPutAll: '{"data":{"state":"stopped"},"event":"baseline","operation":null,"seq":null,"step":null,"time":"2026-12-20T10:00:00+00:00"}';
				lf;
				nextPutAll: '42';
				lf;
				nextPutAll: '{"event": "to' ].
	aJournal := (GtLJournal file: aFile)
			otherEvents: GtLWorkSessionStateLines events;
			yourself.
	aReading := aJournal read.
	self
		assert: (aReading otherLines collect: [ :each | each at: 'event' ]) asArray
		equals: #('baseline').
	self
		assert: aReading problems asArray
		equals: #('line 2 is not a JSON object' 'line 3 is not JSON (a torn line?)').
	^ aReading
]

{ #category : 'examples' }
GtLWorkbenchJournalExamples >> lastOutcomeSurvivesAWorkbenchImageRestart [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-13 agent-workbench/rule-9 lastOutcome stays persisted: the descriptor has the summary of the last operation that ended, so a restarted workbench image shows it'>
	| aWorkSession aScanned |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	self assert: aWorkSession lastOutcome equals: 'Stop image done'.
	self
		assert: (aWorkSession descriptorOnDisk lastOutcome at: 'summary')
		equals: 'Stop image done'.
	aScanned := self restartedWorkbenchImageOf: aWorkSession.
	self assert: aScanned lastOutcome equals: 'Stop image done'.
	^ aScanned
]

{ #category : 'examples' }
GtLWorkbenchJournalExamples >> lineAfterATornLineOfTheWorkbenchJournalIsKept [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.1 a torn last line of the workbench''s own journal, left by a writer that was killed, stays a problem of its own: the line written after it starts on a new line and is read'>
	| aJournal |
	aJournal := GtLWorkbenchExamples new stoppedWorkSession workbench journal.
	aJournal appendOther: 'leaseTaken' time: DateAndTime now data: (Dictionary new at: 'vmSession' put: 'first'; yourself).
	aJournal file
		writeStreamDo: [ :aStream | 
			aStream
				setToEnd;
				nextPutAll: '{"event": "torn' ].
	aJournal appendOther: 'leaseTaken' time: DateAndTime now data: (Dictionary new at: 'vmSession' put: 'second'; yourself).
	self
		assert: ((aJournal otherLines collect: [ :each | (each at: 'data') at: 'vmSession' ]) last: 2) asArray
		equals: #('first' 'second').
	self assert: aJournal problems size equals: 1.
	self assert: (aJournal problems first includesSubstring: 'is not JSON (a torn line?)').
	^ aJournal
]

{ #category : 'examples' }
GtLWorkbenchJournalExamples >> lineThatCannotBeWrittenIsAProblemAndTheLinesAfterItAreWritten [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.1 a line of a work session''s journal that cannot be written (a value that cannot be encoded) writes nothing, is a problem the journal''s Problems view shows next to the problems of reading, and the lines appended after it are written'>
	| aJournal aRefusal theEvents |
	aJournal := GtLWorkbenchExamples new stoppedWorkSession journal.
	aRefusal := [ aJournal
			appendOther: 'observation'
			time: DateAndTime now
			data: (Dictionary new at: 'value' put: Object new; yourself).
		nil ]
			on: GtLJournalUnavailable
			do: [ :anError | anError return: anError messageText ].
	self assert: (aRefusal beginsWith: 'the file system refused: ').
	aJournal appendOther: 'baseline' time: DateAndTime now data: (Dictionary new at: 'state' put: 'stopped'; yourself).
	theEvents := aJournal lines collect: [ :each | each at: 'event' ].
	self assert: theEvents last equals: 'baseline'.
	self assert: (theEvents includes: 'observation') not.
	self assert: aJournal problems size equals: 1.
	self assert: (aJournal problems first beginsWith: 'observation of no operation: the file system refused: ').
	^ aJournal
]

{ #category : 'examples' }
GtLWorkbenchJournalExamples >> operationEndIsJournaledAsAnOutcome [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-1.3 an operation ends with an outcome object, its kind, reason and step; the ended line keeps its state and reason, and a restarted workbench image rebuilds the operation from it'>
	| aWorkSession aStop anEndLine aRestored rewriteEndLine |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aStop := aWorkSession stopAgent.
	self assert: aStop isDone.
	anEndLine := aWorkSession journal lines reversed
			detect: [ :each | (each at: 'event') = 'ended' ].
	self assert: ((anEndLine at: 'data') at: 'state') equals: 'done'.
	self
		assert: (aWorkSession journal operations detect: [ :each | each id = aStop id ]) outcome printString
		equals: aStop outcome printString.
	rewriteEndLine := [ :aBlock | 
		| theLines |
		theLines := aWorkSession journal lines
				collect: [ :each | 
					((each at: 'event') = 'ended' and: [ (each at: 'operation') = aStop id ])
						ifTrue: [ aBlock value: each copy ]
						ifFalse: [ each ] ].
		aWorkSession journal file
			ensureDelete;
			writeStreamDo: [ :aStream | 
				theLines
					do: [ :each | 
						aStream
							nextPutAll: (GtLJson write: each);
							lf ] ].
		aWorkSession journal operations detect: [ :each | each id = aStop id ] ].
	aRestored := rewriteEndLine
			value: [ :aLine | 
				aLine
					at: 'data'
						put: ((aLine at: 'data') copy
								at: 'state' put: 'failed';
								at: 'reason' put: 'port 8300 is taken';
								yourself);
					yourself ].
	self assert: aRestored isFailed.
	self
		assert: aRestored summary
		equals: aStop label , ' failed: port 8300 is taken'.
	^ aRestored
]

{ #category : 'examples' }
GtLWorkbenchJournalExamples >> operationsSurviveAWorkbenchImageRestart [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-13 agent-workbench/client-11.1 a restarted workbench image reads the journal back into the same operations, with their steps, times and trace entries, and lists each operation once'>
	| aWorkSession aScanned theOriginal theRead aCreate |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aScanned := self restartedWorkbenchImageOf: aWorkSession.
	theOriginal := aWorkSession queue history
			select: [ :each | each isRefused not ].
	theRead := aScanned operations.
	self
		assert: (theRead collect: [ :each | each id ]) asArray
		equals: (theOriginal collect: [ :each | each id ]) asArray.
	aCreate := theRead first.
	self assert: aCreate kindKey equals: #create.
	self assert: aCreate isDone.
	self assert: aCreate steps size equals: 18.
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
GtLWorkbenchJournalExamples >> restartedWorkbenchImageOf: aWorkSession [
	"A second workbench image on the same root, in another VM session."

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
GtLWorkbenchJournalExamples >> restartedWorkbenchImageReadsThePlanWithItsIntents [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-13 agent-workbench/rule-14 the journal keeps the plan as it was shown: a restarted workbench image reads each step''s intent and its guard or commit point'>
	| aWorkSession aScanned theOriginal theRead |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aScanned := self restartedWorkbenchImageOf: aWorkSession.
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
GtLWorkbenchJournalExamples >> restartedWorkbenchImageSeesAnImageWithAStaleStatusFileRunning [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-9 a status file written by another VM (a dead process a snapshot heartbeat named) does not keep a live image Starting: a restarted workbench image verifies the image''s control channel and shows it Running'>
	| aWorkSession aStatus aScanned |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aStatus := GtLImageStatus readFromDirectory: aWorkSession directory.
	aStatus
		identity: ((GtLProcessIdentity pid: 59548 startTime: 'Wed Dec  2 03:00:00 2026')
				vmSessionId: 'vm-of-the-saved-image';
				yourself).
	aStatus writeToDirectory: aWorkSession directory.
	aScanned := self restartedWorkbenchImageOf: aWorkSession.
	aScanned workbench monitor probe: aScanned.
	self
		assert: aScanned status state ~= #starting
		description: [ aScanned status printString ].
	self assert: aScanned status state equals: aWorkSession status state.
	self assert: aScanned controlChannel isVerified.
	^ aScanned
]

{ #category : 'examples' }
GtLWorkbenchJournalExamples >> theCreateRowsOfAWorkSessionSurviveAWorkbenchImageRestart [
	"A restarted workbench image knows a work session's target by its id only, while its Create ran under the target's first id: the Create's lines name the id, so the work session's Journal view still shows them."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-3.7 the workbench has one journal view with the lines of all its work sessions, each with its work session, newest first (the last line of the file first among lines of the same time)'>
	| aWorkSession aRestarted theCreateRows |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	theCreateRows := (aWorkSession journalRows select: [ :each | each operationText = 'create' ]) size.
	self assert: theCreateRows > 0.
	aRestarted := self restartedWorkbenchImageOf: aWorkSession.
	self assert: aRestarted operationTarget ids asArray equals: {aRestarted id}.
	self
		assert: (aRestarted journalRows select: [ :each | each operationText = 'create' ]) size
		equals: theCreateRows.
	^ aRestarted journalRows
]

{ #category : 'examples' }
GtLWorkbenchJournalExamples >> theJournalViewSaysWhatALineOfNoOperationSays [
	"The rows of lines of no operation: the head of a generation counts its targets, a lease taken over names the VM session it was taken from, and the line has the time it was written."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-3.7 the workbench has one journal view with the lines of all its work sessions, each with its work session, newest first (the last line of the file first among lines of the same time)'>
	| aTime anEpochsLine aLeaseLine theRows |
	aTime := DateAndTime year: 2026 month: 12 day: 20 hour: 10 minute: 0 second: 0.
	anEpochsLine := GtLJournal
			otherLine: #epochsCarried
			time: aTime
			data: (OrderedDictionary new at: 'epochs' put: (Dictionary new at: 'workbench' put: 3; yourself); yourself).
	aLeaseLine := GtLJournal
			otherLine: #leaseTaken
			time: aTime
			data: (OrderedDictionary new
					at: 'holderId' put: 'h2';
					at: 'vmSession' put: 'vm-2';
					at: 'previousHolderId' put: 'h1';
					at: 'previousVmSession' put: 'vm-1';
					yourself).
	theRows := {anEpochsLine. aLeaseLine} collect: [ :each | GtLWorkbenchJournalLineRow workSessionName: 'workbench' line: each plan: nil ].
	self assert: theRows first whatText equals: 'a rotation carried the epochs of 1 target'.
	self assert: theRows last whatText equals: 'the lease is held by VM session vm-2, taken over from VM session vm-1'.
	self assert: (theRows allSatisfy: [ :each | each timeText notEmpty ]).
	^ theRows
]

{ #category : 'examples - readers' }
GtLWorkbenchJournalExamples >> theJournalViewsShowLinesOfValuesOfAnotherType [
	"The Journal views show every line, also one of values of another type: a time that is not a time, an unobserved since that is not a time, a plan whose steps are not a list. Such a line is shown with what it has, never as an error of the view."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.3 the Journal views show a line of another shape without an error'>
	| aWorkSession aTime theRows theTexts |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aTime := DateAndTime now printString.
	aWorkSession journalFile
		binaryWriteStreamDo: [ :s | 
			s setToEnd.
			{'{"data":{"state":"running"},"event":"baseline","operation":null,"seq":null,"step":null,"time":5}'.
				'{"data":{"state":"running"},"event":"baseline","operation":null,"seq":null,"step":null,"time":"t"}'.
				'{"data":{"state":"running"},"event":"baseline","operation":null,"seq":null,"step":null,"time":[]}'.
				'{"data":{"from":"running","to":"stopped","unobservedSince":5},"event":"observation","operation":null,"seq":null,"step":null,"time":"'
					, aTime , '"}'.
				'{"data":{"plan":{"kind":"x","steps":5}},"event":"started","operation":"bad-steps","seq":1,"step":null,"time":"'
					, aTime , '"}'.
				'{"data":{"message":"m","state":"done"},"event":"stepEnded","operation":"bad-steps","seq":2,"step":1,"time":"'
					, aTime , '"}'}
				do: [ :each | 
					s
						nextPutAll: each utf8Encoded;
						nextPut: 10 ] ].
	theRows := aWorkSession journalRows.
	theTexts := theRows collect: [ :each | each timeText , ' ' , each whatText ].
	self
		assert: (theTexts
				anySatisfy: [ :each | 
					each
						endsWith: 'running → stopped, no operation made it, while no workbench image ran (since 5)' ]).
	self
		assert: (theTexts anySatisfy: [ :each | each endsWith: 'step 1: done (m)' ]).
	self
		assert: (theTexts anySatisfy: [ :each | each endsWith: 'asked by API; 0 steps' ]).
	self
		assert: (theTexts
				count: [ :each | each = ' observed running, the state the next workbench image compares with' ])
		equals: 3.
	self
		assert: (aWorkSession workbench journalRows
				collect: [ :each | each timeText , each whatText ]) notEmpty.
	^ theRows
]

{ #category : 'examples' }
GtLWorkbenchJournalExamples >> theTargetTakesTheJournalOfItsNewFolderOnceWhenSeveralAskAtOnce [
	"A work session's target takes the journal of its folder once that folder is known. Processes that ask for it at that moment, while making the journal takes time, all get the one journal it took (GtLWorkSessionTarget class>>#journalSwitch)."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.3 a target takes the journal of its new folder once, also when several processes ask at once'>
	| aWorkSession aTarget aWorkbench theJournals theDone |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aTarget := aWorkSession operationTarget.
	aWorkbench := aWorkSession workbench.
	aTarget
		instVarNamed: 'journal'
		put: (GtLJournal file: FileSystem memory / 'before the folder.jsonl').
	theJournals := OrderedCollection new.
	theDone := Semaphore new.
	aWorkbench primitiveChangeClassTo: GtLExampleSlowJournalWorkbench basicNew.
	[ 1
		to: 5
		do: [ :each | 
			[ [ theJournals add: aTarget journal ]
				on: Error
				do: [ :anError | anError return: (theJournals add: anError) ].
			theDone signal ] forkAt: Processor activePriority - 1 ].
	5 timesRepeat: [ theDone waitTimeoutSeconds: 5 ] ]
		ensure: [ aWorkbench primitiveChangeClassTo: GtLWorkbench basicNew ].
	self assert: theJournals size equals: 5.
	self assert: (theJournals allSatisfy: [ :each | each == aTarget journal ]).
	self assert: aTarget journal file equals: aWorkSession journalFile.
	^ aTarget journal
]

{ #category : 'examples' }
GtLWorkbenchJournalExamples >> unreadableLineOfTheWorkbenchJournalIsAProblemInItsJournalView [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.1 a line of the workbench''s own journal that does not parse is a problem shown first in the workbench''s Journal view, and the other lines stay'>
	| aWorkbench theRows |
	aWorkbench := GtLWorkbenchExamples new stoppedWorkSession workbench.
	aWorkbench journal appendOther: 'leaseTaken' time: DateAndTime now data: (Dictionary new at: 'vmSession' put: 'vm-gone'; yourself).
	aWorkbench layout journalFile
		writeStreamDo: [ :aStream | 
			aStream
				setToEnd;
				nextPutAll: '{"event": "leaseTak' ].
	theRows := aWorkbench journalRows.
	self assert: theRows first eventText equals: 'problem'.
	self assert: (theRows first whatText includesSubstring: 'is not JSON (a torn line?)').
	self assert: theRows first objectToOpen equals: aWorkbench journal.
	self
		assert: (theRows allButFirst
				anySatisfy: [ :each | each eventText = 'leaseTaken' and: [ each whatText = 'the lease is held by VM session vm-gone' ] ]).
	self assert: aWorkbench journalLines size equals: theRows size - 1.
	^ theRows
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
				inject: aWorkbench journal lines size
				into: [ :aSum :each | aSum + each journal lines size ]).
	self
		assert: (theLines
				allSatisfy: [ :each | 
					(each value at: 'operation') isNil
						or: [ aWorkbench workSessions anySatisfy: [ :aSession | aSession name = each key ] ] ]).
	self
		assert: (theLines
				overlappingPairsCollect: [ :a :b | 
					(aWorkbench timeOfJournalLine: a value)
						>= (aWorkbench timeOfJournalLine: b value) ]) asSet asArray
		equals: #(true).
	self assert: theLines first value equals: aWorkSession journal lines last.
	self
		assert: (theLines anySatisfy: [ :each | (each value at: 'event') = 'ended' ]).
	self
		assert: ((aWorkbench journalRows
				select: [ :each | each eventText = 'started' ]
				thenCollect: [ :each | each whatText ]) asSet includesAll: #('asked by API; 1 step' 'asked by API; 2 steps')).
	aView := aWorkbench gtJournalFor: GtPhlowEmptyView new.
	self
		assert: (aView columns collect: [ :each | each title asString ]) asArray
		equals: #('Time' 'Work session' 'Event' 'Operation' 'What').
	^ aView
]
