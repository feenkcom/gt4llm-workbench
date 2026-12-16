"
I am the examples of one writer per root: only the lease holder writes under the root, a copy of a manager image starts inactive, and a descriptor write never drops what another object persisted. I also show the delete that finishes after its commit point and the rescan that keeps its readers.
"
Class {
	#name : 'GtLWorkbenchOneWriterExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Examples'
}

{ #category : 'examples' }
GtLWorkbenchOneWriterExamples >> aHolderRenewingItsLockNeverLetsANewcomerCreateIt [
	"A manager that starts while the holder renews its lock finds the lock in place: the renewal never removes the file, so the newcomer cannot create it and the holder keeps it."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-3 the holder''s renewal keeps the lock in place; only a takeover renames it away'>
	| aFile aMine aRenewed aHolder aNewcomer theAnswers |
	aFile := FileSystem memory root / 'manager.lock'.
	aMine := OrderedDictionary new
			at: 'holderId' put: 'holder';
			at: 'heartbeat' put: 'first';
			yourself.
	aRenewed := aMine copy
			at: 'heartbeat' put: 'second';
			yourself.
	(GtLOwnedLock on: aFile) createWith: aMine.
	theAnswers := Dictionary new.
	aNewcomer := [ theAnswers
			at: 'newcomer'
			put: ((GtLOwnedLock on: aFile)
					createWith: (OrderedDictionary new
							at: 'holderId' put: 'newcomer';
							yourself)) ].
	aHolder := (GtLRacingOwnedLock on: aFile)
			rival: aNewcomer;
			yourself.
	theAnswers at: 'holder' put: (aHolder renew: aMine with: aRenewed).
	self assert: (theAnswers at: 'newcomer') not.
	self assert: (theAnswers at: 'holder').
	self assert: (GtLOwnedLock on: aFile) contents equals: aRenewed.
	^ theAnswers
]

{ #category : 'examples' }
GtLWorkbenchOneWriterExamples >> aStepWhoseWriteTheLeaseRefusesFails [
	"Another manager took the lease while the step ran: its write of session.json is refused, and the step fails with why, instead of passing while nothing was persisted."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-3 a write that the lease refuses fails its step with the reason'>
	| aWorkSession anOperation |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	anOperation := aWorkSession
			submit: #stopAgent
			building: [ :theOperation | 
				theOperation
					addStep: 'Write session.json'
					do: [ :aStep | 
						aWorkSession workbench lease beHeldByAnother.
						aWorkSession writeDescriptor ] ].
	self assert: anOperation isFailed.
	self
		assert: (anOperation summary includesSubstring: 'another GT image manages these sessions')
		description: [ anOperation summary ].
	^ anOperation
]

{ #category : 'private' }
GtLWorkbenchOneWriterExamples >> contentsOfFilesUnder: aDirectory [
	^ (aDirectory allFiles collect: [ :each | each fullName -> each contents ])
		asDictionary
]

{ #category : 'examples' }
GtLWorkbenchOneWriterExamples >> copiedManagerImageIsInactiveAndNeverRenewsTheLease [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-3 agent-workbench/request-1.12 a copy of a manager image runs the same objects in another VM session; it never renews the original''s lease and starts read-only'>
	| aWorkSession aWorkbench theFilesBefore aHolderId anActivation |
	aWorkSession := self workSessions createdWorkSession.
	aWorkbench := aWorkSession workbench.
	aWorkbench environment vmSessionId: 'vm-of-the-original'.
	self assert: aWorkbench lease acquire.
	aHolderId := aWorkbench lease holderId.
	aWorkbench environment vmSessionId: 'vm-of-the-copy'.
	theFilesBefore := self contentsOfFilesUnder: aWorkbench layout root.
	aWorkbench lease renew.
	self assert: aWorkbench lease state equals: #heldByAnother.
	self assert: aWorkbench isReadOnly.
	aWorkbench monitor tick.
	anActivation := GtLWorkbenchActivation
			workbench: aWorkbench
			imageDirectory: aWorkbench layout root parent / 'copied-manager-image'.
	anActivation
		resetForImageDirectory: aWorkbench layout root parent / 'copied-manager-image'
		environmentVariables: Dictionary new.
	[ self assert: anActivation startUp ] ensure: [ aWorkbench monitor stop ].
	self assert: aWorkbench lease holderId ~= aHolderId.
	self assert: aWorkbench isReadOnly.
	self assert: aWorkSession stopAgent isRefused.
	self
		assert: (self contentsOfFilesUnder: aWorkbench layout root)
		equals: theFilesBefore.
	^ aWorkbench lease
]

{ #category : 'examples' }
GtLWorkbenchOneWriterExamples >> everyEntryPointActivatesThroughTheGate [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-11.1 agent-workbench/client-11.3 the entry points activate a workbench through one gate (GtLWorkbenchActivation>>activatedWorkbench): a manager image gets the lease and the monitor, a session image activates nothing; the manager service port is a setting that is read back'>
	| aWorkSession aWorkbench aSessionImage aManager aReadBack |
	aWorkSession := self workSessions createdWorkSession.
	aSessionImage := GtLWorkbenchActivation
			workbench: (GtLWorkbench
					root: aWorkSession workbench layout root
					environment: aWorkSession environment)
			imageDirectory: aWorkSession installation directory.
	self assert: aSessionImage activatedWorkbench isNil.
	self assert: aSessionImage workbench monitor isRunning not.
	self assert: aSessionImage workbench lease state equals: #notAcquired.
	aWorkbench := GtLWorkbench
			root: aWorkSession workbench layout root
			environment: aWorkSession environment.
	aManager := GtLWorkbenchActivation
			workbench: aWorkbench
			imageDirectory: aWorkbench layout root parent / 'manager-image'.
	[ self assert: aManager activatedWorkbench == aWorkbench.
	self assert: aWorkbench monitor isRunning.
	self assert: aWorkbench lease state equals: #held ]
		ensure: [ aWorkbench monitor stop ].
	aWorkbench settings managerMcpPort: 8490.
	aWorkbench saveSettings.
	aReadBack := GtLWorkbench
			root: aWorkbench layout root
			environment: aWorkbench environment.
	self assert: aReadBack settings managerMcpPort equals: 8490.
	aWorkbench lease release.
	^ aReadBack settings
]

{ #category : 'examples' }
GtLWorkbenchOneWriterExamples >> leaseIsRenewedInItsOwnProcessWhileTheMonitorDoesNotTick [
	"The renewal does not wait for the monitor: with no tick at all, a lease whose heartbeat went old is renewed within a period, by a process above the monitor's priority."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-3 the lease is renewed in its own process, not in the monitor''s tick'>
	| aWorkbench aLease anOld aPriority |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkbench settings monitorPeriod: 50 milliSeconds.
	aLease := aWorkbench lease.
	self assert: aLease acquire.
	anOld := aLease lock contents copy
			at: 'heartbeat' put: '2000-01-01T00:00:00+00:00';
			yourself.
	(GtLAtomicFile on: aLease file) writeJson: anOld.
	[ aLease startRenewing.
	aPriority := aLease renewal priority.
	40
		timesRepeat: [ (aLease lock contents at: 'heartbeat') = (anOld at: 'heartbeat')
				ifTrue: [ (Delay forMilliseconds: 25) wait ] ] ]
		ensure: [ aLease stopRenewing ].
	self assert: aWorkbench monitor isRunning not.
	self assert: aPriority > aWorkbench settings backgroundPriority.
	self
		assert: (aLease lock contents at: 'heartbeat')
		equals: (aLease holderContents at: 'heartbeat').
	self assert: aLease isRenewing not.
	^ aLease
]

{ #category : 'examples' }
GtLWorkbenchOneWriterExamples >> readOnlyManagerNeverWritesASessionFile [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-3 a workbench that does not hold the lease writes nothing under the root, its monitor included'>
	| aWorkSession aHolder aReader theFilesBefore |
	aWorkSession := self workSessions createdWorkSession.
	aHolder := aWorkSession workbench.
	self assert: aHolder lease acquire.
	aReader := GtLWorkbench
			root: aHolder layout root
			environment: aHolder environment.
	self assert: aReader lease acquire not.
	aReader catalog scan.
	self assert: aWorkSession stopAgent isDone.
	self
		assert: (aWorkSession launch: (GtLAgentLaunch newConversationWith: 'And now the tests'))
				isDone.
	self workSessions
		writeHookRecord: 'Stop'
		of: aWorkSession
		data: (Dictionary new
				at: 'hook_event_name' put: 'Stop';
				yourself).
	aReader environment clock advance: aReader monitor resourcePeriod + 1 second.
	self assert: aHolder lease acquire.
	theFilesBefore := self contentsOfFilesUnder: aHolder layout root.
	aReader monitor probeAll.
	aReader monitor tick.
	aReader refresh.
	aReader saveSettings.
	self
		assert: (self contentsOfFilesUnder: aHolder layout root)
		equals: theFilesBefore.
	self assert: aReader isReadOnly.
	self assert: aWorkSession conversations size equals: 2.
	^ aReader
]

{ #category : 'examples' }
GtLWorkbenchOneWriterExamples >> staleRowWriteKeepsEveryRunKeyAnotherWriterChanged [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-3 a run merges every key of its dictionary (not a list kept by hand): a stale row''s write keeps the run identity and the prompt another writer changed'>
	| aWorkSession aSecond aStaleRow aRun theRunOnDisk |
	aWorkSession := self workSessions createdWorkSession.
	aSecond := GtLWorkbench
			root: aWorkSession workbench layout root
			environment: aWorkSession environment.
	aSecond catalog scan.
	aStaleRow := aSecond workSessionNamed: aWorkSession name.
	aRun := aWorkSession currentRun.
	aRun identity: nil.
	aRun prompt: 'the prompt another writer recorded'.
	aWorkSession writeDescriptor.
	aStaleRow writeDescriptor.
	theRunOnDisk := ((GtLWorkSessionDescriptor
			readFromDirectory: aWorkSession directory) conversations first at: 'runs')
			last.
	self assert: (theRunOnDisk at: 'identity') isNil.
	self
		assert: (theRunOnDisk at: 'prompt')
		equals: 'the prompt another writer recorded'.
	self assert: aStaleRow currentRun identity isNil.
	^ theRunOnDisk
]

{ #category : 'examples' }
GtLWorkbenchOneWriterExamples >> staleRowWriteKeepsTheAppearanceAnotherWriterChanged [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-3 the descriptor merges every key of its dictionary: a stale row''s write keeps a key no hand list named (the appearance) that another writer changed'>
	| aWorkSession aSecond aStaleRow theOnDisk |
	aWorkSession := self workSessions createdWorkSession.
	aSecond := GtLWorkbench
			root: aWorkSession workbench layout root
			environment: aWorkSession environment.
	aSecond catalog scan.
	aStaleRow := aSecond workSessionNamed: aWorkSession name.
	aWorkSession appearance agentColorName: 'the other writer''s agent colour'.
	aWorkSession writeDescriptor.
	aStaleRow writeDescriptor.
	theOnDisk := (GtLWorkSessionDescriptor
			readFromDirectory: aWorkSession directory) appearance.
	self
		assert: theOnDisk agentColorName
		equals: 'the other writer''s agent colour'.
	self
		assert: aStaleRow appearance agentColorName
		equals: 'the other writer''s agent colour'.
	^ theOnDisk
]

{ #category : 'examples' }
GtLWorkbenchOneWriterExamples >> staleRowWriteKeepsTheConversationAfterAClear [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.12 a new conversation in the same run is a new conversation: a stale row''s write keeps both, though they share the run'>
	| aWorkSession aSecond aStaleRow aFile theOnDisk |
	aWorkSession := GtLWorkSessionViewsExamples new workSessionWithThreeTurns.
	aSecond := GtLWorkbench
			root: aWorkSession workbench layout root
			environment: aWorkSession environment.
	aSecond catalog scan.
	aStaleRow := aSecond workSessionNamed: aWorkSession name.
	aFile := GtLConversationChatExamples new
			append: (GtLConversationChatExamples new linesOfTurn: 1 at: aWorkSession now)
			to: aWorkSession agentHome / 'cleared.jsonl'.
	GtLWorkbenchExamples new
		writeHookRecord: 'sessionstart'
		of: aWorkSession
		data: (Dictionary new
				at: 'session_id' put: 'conversation-after-clear';
				at: 'transcript_path' put: aFile fullName;
				at: 'source' put: 'clear';
				yourself).
	aWorkSession workbench monitor tick.
	aWorkSession writeDescriptor.
	aStaleRow writeDescriptor.
	theOnDisk := (GtLWorkSessionDescriptor
			readFromDirectory: aWorkSession directory) conversations.
	self
		assert: (theOnDisk collect: [ :each | each at: 'conversationId' ]) asArray
		equals: {aWorkSession conversations first conversationId.
				'conversation-after-clear'}.
	self assert: aStaleRow conversations size equals: 2.
	self
		assert: aStaleRow currentConversation conversationId
		equals: 'conversation-after-clear'.
	^ theOnDisk
]

{ #category : 'examples' }
GtLWorkbenchOneWriterExamples >> staleRowWriteKeepsTheConversationIdAnotherWriterCaptured [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-3 a conversation merges every key of its dictionary with disk wins unless I changed it: a stale row''s write keeps the conversation id and transcript another writer captured, and the stale row takes them over'>
	| aWorkSession aSecond aStaleRow aConversation aStaleConversation theOnDisk |
	aWorkSession := self workSessions createdWorkSession.
	aSecond := GtLWorkbench
			root: aWorkSession workbench layout root
			environment: aWorkSession environment.
	aSecond catalog scan.
	aStaleRow := aSecond workSessionNamed: aWorkSession name.
	aConversation := aWorkSession currentConversation.
	aConversation
		conversationId: 'acp-remote-session-2';
		transcriptFile: aWorkSession directory / 'captured.jsonl'.
	aWorkSession writeDescriptor.
	aStaleConversation := aStaleRow currentConversation.
	self assert: aStaleConversation conversationId ~= 'acp-remote-session-2'.
	aStaleRow writeDescriptor.
	theOnDisk := (GtLWorkSessionDescriptor
			readFromDirectory: aWorkSession directory) conversations.
	self assert: theOnDisk size equals: 1.
	self
		assert: (theOnDisk first at: 'conversationId')
		equals: 'acp-remote-session-2'.
	self
		assert: (theOnDisk first at: 'transcript')
		equals: (aWorkSession directory / 'captured.jsonl') fullName.
	self assert: aStaleConversation conversationId equals: 'acp-remote-session-2'.
	^ theOnDisk
]

{ #category : 'examples' }
GtLWorkbenchOneWriterExamples >> staleRowWriteKeepsTheRunEndAnotherWriterPersisted [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-3 agent-workbench/rule-12 the read-modify-write of session.json is disk wins unless I changed it, per key: a stale row''s write does not undo a run''s end, and the stale row takes the end over'>
	| aWorkSession aFirst aSecond aStaleRow aRunOnDisk theRuns aStaleRun |
	aWorkSession := self workSessions createdWorkSession.
	aFirst := aWorkSession workbench.
	aSecond := GtLWorkbench
			root: aFirst layout root
			environment: aFirst environment.
	aSecond catalog scan.
	aStaleRow := aSecond workSessionNamed: aWorkSession name.
	self assert: aWorkSession stopAgent isDone.
	aRunOnDisk := ((GtLWorkSessionDescriptor
			readFromDirectory: aWorkSession directory) conversations first at: 'runs')
			last.
	self assert: (aRunOnDisk at: 'endedAt') notNil.
	aStaleRun := aStaleRow conversations first runs last.
	self assert: aStaleRun endedAt isNil.
	aStaleRow writeDescriptor.
	theRuns := (GtLWorkSessionDescriptor readFromDirectory: aWorkSession directory)
			conversations first at: 'runs'.
	self assert: (theRuns last at: 'endedAt') equals: (aRunOnDisk at: 'endedAt').
	self
		assert: (theRuns last at: 'endReason')
		equals: (aRunOnDisk at: 'endReason').
	self assert: aStaleRun endedAt notNil.
	self assert: aStaleRun endReason equals: (aRunOnDisk at: 'endReason').
	^ theRuns
]

{ #category : 'examples' }
GtLWorkbenchOneWriterExamples >> twoManagersTakingOverAStaleLockAtOnceLeaveOneHolder [
	"Both managers judge the same lock stale. The rival takes it over right after the first one read it during its own takeover: still only one of them holds it, and the file names that one."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-3 takeover by rename to a unique name: two managers that take over one stale lock at once never both hold it'>
	| aFile aStale aFirst aRival theAnswers |
	aFile := FileSystem memory root / 'workbench.lock'.
	aStale := OrderedDictionary new
			at: 'holderId' put: 'a manager that died';
			yourself.
	(GtLOwnedLock on: aFile) createWith: aStale.
	theAnswers := Dictionary new.
	aRival := GtLOwnedLock on: aFile.
	aFirst := (GtLRacingOwnedLock on: aFile)
			rival: [ theAnswers
					at: 'rival'
					put: (aRival
							acquireWith: (OrderedDictionary new
									at: 'holderId' put: 'rival';
									yourself)
							ifStale: [ :theContents | true ]) ];
			yourself.
	theAnswers
		at: 'first'
		put: (aFirst
				acquireWith: (OrderedDictionary new
						at: 'holderId' put: 'first';
						yourself)
				ifStale: [ :theContents | (theContents at: 'holderId') = 'a manager that died' ]).
	self
		assert: ((theAnswers associations select: [ :each | each value ])
				collect: [ :each | each key ])
		equals: {aRival contents at: 'holderId'}.
	self
		assert: (aFile parent children collect: [ :each | each basename ]) asArray
		equals: #('workbench.lock').
	^ theAnswers
]

{ #category : 'examples' }
GtLWorkbenchOneWriterExamples >> twoWorkbenchObjectsOnOneRootDoNotLoseAConversation [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-3 agent-workbench/rule-12 a descriptor write is a read-modify-write; a stale object never drops a conversation another object persisted'>
	| aWorkSession aFirst aSecond aStaleRow theConversations |
	aWorkSession := self workSessions createdWorkSession.
	aFirst := aWorkSession workbench.
	aSecond := GtLWorkbench
			root: aFirst layout root
			environment: aFirst environment.
	aSecond catalog scan.
	aStaleRow := aSecond workSessionNamed: aWorkSession name.
	self assert: aWorkSession stopAgent isDone.
	self
		assert: (aWorkSession launch: (GtLAgentLaunch newConversationWith: 'And now the tests'))
				isDone.
	self assert: aStaleRow conversations size equals: 1.
	aStaleRow writeDescriptor.
	theConversations := (GtLWorkSessionDescriptor
			readFromDirectory: aWorkSession directory) conversations.
	self assert: theConversations size equals: 2.
	self
		assert: (theConversations collect: [ :each | (each at: 'runs') size ]) asArray
		equals: #(1 1).
	self assert: aStaleRow conversations size equals: 2.
	^ aStaleRow
]

{ #category : 'accessing' }
GtLWorkbenchOneWriterExamples >> workSessions [
	^ GtLWorkbenchExamples new
]
