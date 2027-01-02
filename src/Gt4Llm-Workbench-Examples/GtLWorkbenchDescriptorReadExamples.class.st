"
I test how a row of the workbench lives with a `session.json` that cannot be read as this workbench image wrote it.

A row is identified by its folder, and a descriptor that does not read is a problem of the row (the state Descriptor problem), never a failed scan. The examples cover:
- a copied session folder is its own row, whose descriptor names another folder, and it takes no image process from the original ({{gtMethod:GtLWorkbenchDescriptorReadExamples>>#copiedFolderIsItsOwnRow}})
- the Delete of a copied folder keeps the agent folder and the trust entry the original uses (the example below)
- a descriptor with missing keys, of a newer format (the row refuses what would write it) or of format 1 (the row says to create the work session again) is a Descriptor problem
- so is a strategy no class reads, also nested in another ({{gtMethod:GtLWorkbenchDescriptorReadExamples>>#unresolvedNestedStrategyIsADescriptorProblem}}), and a descriptor whose parts fail to apply leaves the work session as it was
- a known row whose `session.json` turns unreadable keeps its spec, facts and state, shows the problem and writes no descriptor until the file reads again ({{gtMethod:GtLWorkbenchDescriptorReadExamples>>#knownRowWhoseDescriptorTurnsUnreadableKeepsItsStateAndShowsTheProblem}})
- a work session has one list of problems: blocking ones hold Descriptor problem, notes keep the state, and an operation's problems are notes ({{gtMethod:GtLWorkbenchDescriptorReadExamples>>#aWorkSessionHasOneListOfProblemsThatBlockOrAreNotes}})
- a live image is never trapped in a problem row: Stop image and Kill image stay offered ({{gtMethod:GtLWorkbenchDescriptorReadExamples>>#problemRowWithItsImageAliveOffersStopAndKill}})
- a rescan applies only a `session.json` that changed, so the conversations and their transcript readers stay

{{gtExample:GtLWorkbenchDescriptorReadExamples>>#deleteOfACopiedFolderSaysItKeepsTheOriginalsAgentFolderAndTrust|codeExpanded=false|previewExpanded=true|previewHeight=200}}
"
Class {
	#name : 'GtLWorkbenchDescriptorReadExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-Model',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Model'
}

{ #category : 'examples' }
GtLWorkbenchDescriptorReadExamples >> aLastOutcomeThatIsNotPersistedIsANoteUntilTheNextWrite [
	"The write of the last outcome fails because another workbench image wrote a session.json of a newer format after the last scan, which is never written over (the file reads, so this is not the case of a session.json that does not read). The failure is a note of the row, not a problem of the descriptor."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-23 a last outcome that cannot be written is a note of the row, not a problem of the descriptor: the state stays and Start is allowed; the next write that succeeds clears it'>
	| aWorkSession aWorkbench aFile theGoodBytes aNewer |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aWorkbench := aWorkSession workbench.
	aFile := aWorkSession fileNamed: GtLWorkSessionDescriptor fileName.
	theGoodBytes := aFile contents.
	aNewer := GtLCanonicalJson readFile: aFile.
	aNewer
		at: GtLWorkSessionDescriptor jsonFormat versionKey
		put: GtLWorkSessionDescriptor jsonFormat version + 1.
	GtLCanonicalJson write: aNewer toFile: aFile.
	aWorkSession persistAndProbe.
	self
		assert: (aWorkSession problems notes
				anySatisfy: [ :each | 
					each
						beginsWith: 'last outcome not persisted: session.json is not written over: ' ])
		description: [ aWorkSession problems notes printString ].
	self assert: aWorkSession problems blocking isEmpty.
	aFile ensureDelete
		writeStreamDo: [ :aStream | aStream nextPutAll: theGoodBytes ].
	aWorkbench monitor probe: aWorkSession.
	self assert: aWorkSession status state equals: GtLWorkSessionState stopped.
	self assert: (aWorkSession status allows: #startImage).
	self
		assert: (aWorkSession status label includesSubstring: 'last outcome not persisted').
	aWorkSession writeDescriptor.
	self
		assert: (aWorkSession problems notes
				noneSatisfy: [ :each | each beginsWith: 'last outcome not persisted' ]).
	aWorkbench monitor probe: aWorkSession.
	self
		assert: (aWorkSession status label includesSubstring: 'last outcome not persisted') not.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchDescriptorReadExamples >> aSessionJsonThatTurnsUnreadableIsNeverWrittenOver [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-23 a session.json that turns unreadable after the last scan is never written over: the write is refused with the reason and the file stays as it is'>
	| aWorkSession aFile theTornBytes anError |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aFile := self tearDescriptorOf: aWorkSession.
	theTornBytes := aFile contents.
	anError := [ aWorkSession writeDescriptor.
		nil ] on: Error do: [ :each | each ].
	self assert: anError notNil.
	self
		assert: (anError messageText
				beginsWith: 'session.json does not read, so it is not written over: ').
	self assert: aFile contents equals: theTornBytes.
	^ anError
]

{ #category : 'examples' }
GtLWorkbenchDescriptorReadExamples >> aWorkSessionHasOneListOfProblemsThatBlockOrAreNotes [
	"The problems of an operation reach its work session as notes of its row: the state stays, and the next operation that ends replaces them. A blocking problem holds the row in Descriptor problem. The Problems view lists both kinds."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-23 a work session has one list of problems: blocking ones, which hold the state Descriptor problem, and notes, which change no state; an operation''s problems are notes of its work session'>
	| aWorkSession aWorkbench aScheduler aStart aStop |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aWorkbench := aWorkSession workbench.
	aScheduler := GtLSteppedScheduler new.
	aWorkbench system scheduler: aScheduler.
	aStart := aWorkSession startImage.
	aStart
		addEndAction: [ :anOperation | self error: 'the example end action fails' ].
	[ aScheduler pending isEmpty ] whileFalse: [ aScheduler runNext ].
	self assert: aStart isDone.
	self
		assert: aWorkSession problems notes
		equals: {aStart label , ': an end action failed: the example end action fails'}.
	aWorkbench monitor probe: aWorkSession.
	self assert: aWorkSession status state equals: GtLWorkSessionState running.
	self
		assert: (aWorkSession status label includesSubstring: 'an end action failed').
	aStop := aWorkSession stopImage.
	[ aScheduler pending isEmpty ] whileFalse: [ aScheduler runNext ].
	self assert: aStop isDone.
	self assert: aWorkSession problems notes isEmpty.
	aWorkSession problems add: 'the example problem'.
	aWorkbench monitor probe: aWorkSession.
	self
		assert: aWorkSession status state
		equals: GtLWorkSessionState descriptorProblem.
	self assert: aWorkSession status reason equals: 'the example problem'.
	aWorkSession problems descriptorWriteProblem: 'the example note'.
	self
		assert: aWorkSession problems rows
		equals: {#blocking -> 'the example problem'.
				#note -> 'the example note'}.
	^ aWorkSession problems
]

{ #category : 'examples - identity by folder' }
GtLWorkbenchDescriptorReadExamples >> copiedFolderIsItsOwnRow [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-2 identity by place: a copied session folder is its own row with a problem (its descriptor names another folder); only Delete and Open folder are offered, the original row is untouched'>
	| aWorkSession aWorkbench aCopy aRow |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aWorkbench := aWorkSession workbench.
	aCopy := aWorkSession directory parent / 'copy-of-it'.
	aWorkSession directory copyAllTo: aCopy.
	aWorkbench refresh.
	self assert: aWorkbench workSessions size equals: 2.
	aRow := aWorkbench workSessionNamed: 'copy-of-it'.
	self assert: aRow ~~ aWorkSession.
	self assert: aRow directory equals: aCopy.
	self assert: aRow status state equals: GtLWorkSessionState descriptorProblem.
	self assert: (aRow status reason includesSubstring: 'not its folder').
	self
		assert: aRow status allowedOperations
		equals: #(#delete #openFolder #rename).
	self assert: aWorkSession status state equals: GtLWorkSessionState stopped.
	^ aRow
]

{ #category : 'examples' }
GtLWorkbenchDescriptorReadExamples >> copiedRunningFolderTakesNoImageProcess [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-2 agent-workbench/rule-8 a copied folder of a running work session is a problem row that takes no image process from its descriptor or its status file; it can be deleted while the original runs, and the original keeps its VM'>
	| aWorkSession aWorkbench aCopy aRow aDelete |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkbench := aWorkSession workbench.
	self assert: aWorkSession stopAgent isDone.
	aCopy := aWorkSession directory parent / 'copy-of-running'.
	aWorkSession directory copyAllTo: aCopy.
	aWorkbench refresh.
	aWorkbench monitor probeAll.
	aRow := aWorkbench workSessions detect: [ :each | each directory = aCopy ].
	self assert: aRow imageController myLiveClaims isEmpty.
	aDelete := aRow delete.
	self
		assert: {aDelete isDone.
				aCopy exists.
				aWorkSession imageController identity
					isAliveIn: aWorkbench system host processes.
				aWorkSession installation isCompleteOn: GtLHost macOS}
		equals: {true.
				false.
				true.
				true}.
	^ aDelete
]

{ #category : 'examples' }
GtLWorkbenchDescriptorReadExamples >> deleteOfACopiedFolderSaysItKeepsTheOriginalsAgentFolderAndTrust [
	"A copied session folder names the original's agent folder. Its Delete plan says that it keeps both the folder and its trust entry, because the original uses them."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-2 a copy takes no agent folder: its Delete keeps what the original uses, and its plan says so'>
	| aRow theIntents anOriginal |
	aRow := self copiedFolderIsItsOwnRow.
	anOriginal := aRow workbench workSessions detect: [ :each | each ~~ aRow ].
	theIntents := ((aRow menuItems detect: [ :each | each kind key = #delete ])
			plan steps
			select: [ :each | #('Remove trust' 'Agent folder') includes: each label ])
			collect: [ :each | each planText ].
	self
		assert: theIntents asArray
		equals: {'Remove trust: keeps the trust entry: ' , anOriginal titleAndName
					, ' uses the folder'.
				'Agent folder: keeps the agent folder '
					, aRow agentFolder directory fullName , ': ' , anOriginal titleAndName
					, ' uses it; the conversations stay in its Claude folder '
					, (anOriginal spec agentKind claudeFolderIn: anOriginal) fullName
					, ', with Claude Code''s memory of the folder'}.
	^ theIntents
]

{ #category : 'examples' }
GtLWorkbenchDescriptorReadExamples >> descriptorThatFailsToApplyLeavesTheWorkSessionAsItWas [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-3.2 C #2: a descriptor whose parts do not read leaves the work session as it was: no slot is half-applied'>
	| aWorkSession aDescriptor aDictionary aBroken anError |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aDescriptor := aWorkSession descriptorFile descriptor.
	aDictionary := aDescriptor asDictionary copy.
	aDictionary at: 'title' put: 'A title that must not be applied'.
	aDictionary at: 'installation' put: 42.
	aBroken := GtLWorkSessionDescriptor
			fromDictionary: aDictionary
			directory: aWorkSession directory.
	anError := [ aWorkSession applyDescriptor: aBroken.
		nil ] on: Error do: [ :each | each ].
	self assert: anError notNil.
	self assert: aWorkSession descriptorFile descriptor == aDescriptor.
	self assert: aWorkSession title equals: aDescriptor title.
	self assert: aWorkSession installation notNil.
	^ aWorkSession
]

{ #category : 'examples - identity by folder' }
GtLWorkbenchDescriptorReadExamples >> descriptorWithMissingKeysIsAProblemRow [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-1.3 agent-workbench/rule-5 a descriptor with missing keys never raises in the list, the tool or the workbench MCP tools; it is a problem row that offers only safe operations'>
	| aWorkbench aDirectory aRow theSummaries |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aDirectory := (aWorkbench layout sessionsDirectory / 'bare')
			ensureCreateDirectory.
	GtLCanonicalJson
		write: (OrderedDictionary new
				at: 'formatVersion' put: GtLWorkSessionDescriptor jsonFormat version;
				at: 'name' put: 'bare';
				yourself)
		toFile: aDirectory / 'session.json'.
	aWorkbench refresh.
	aRow := aWorkbench workSessionNamed: 'bare'.
	self assert: aRow status state equals: GtLWorkSessionState descriptorProblem.
	self assert: (aRow problems blocking includes: 'the spec has no image source').
	self
		assert: aRow status allowedOperations
		equals: #(#delete #openFolder #rename).
	self assert: aRow printString notEmpty.
	self assert: aRow nowText notNil.
	self assert: aRow portsText notNil.
	self assert: aRow title equals: 'bare'.
	theSummaries := GtLWorkbenchMcpToolsExamples new summariesOf: aWorkbench.
	self assert: theSummaries size equals: 1.
	^ aRow
]

{ #category : 'examples' }
GtLWorkbenchDescriptorReadExamples >> knownRowWhoseDescriptorTurnsUnreadableKeepsItsStateAndShowsTheProblem [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-23 agent-workbench/client-1.3 a known row whose session.json turns unreadable keeps its spec, facts and state, shows the problem on the row, writes no descriptor until it reads again, and the scan goes on with the next row'>
	| aWorkSession aWorkbench aSecond aFile theGoodBytes theTornBytes theRows |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aWorkbench := aWorkSession workbench.
	aSecond := (aWorkbench
			create: ((GtLWorkbenchExamples new requestIn: aWorkbench)
					title: 'Second session';
					yourself)) workSession.
	theGoodBytes := (aWorkSession directory / GtLWorkSessionDescriptor fileName)
			contents.
	aFile := self tearDescriptorOf: aWorkSession.
	theTornBytes := aFile contents.
	theRows := aWorkbench catalog scan.
	self assert: theRows size equals: 2.
	self assert: aSecond descriptorFile descriptor notNil.
	self assert: aWorkSession title equals: 'Fix the debugger'.
	self assert: aWorkSession problems blocking isEmpty.
	aWorkbench catalog scan.
	self assert: aWorkSession problems notes size equals: 1.
	self
		assert: (aWorkSession problems notes first beginsWith: 'session.json cannot be read').
	aWorkbench monitor probe: aWorkSession.
	self assert: aWorkSession status state equals: GtLWorkSessionState stopped.
	self
		assert: (aWorkSession status label includesSubstring: 'session.json cannot be read').
	self assert: (aWorkSession status allows: #startImage).
	aWorkSession writeDescriptor.
	self assert: aFile contents equals: theTornBytes.
	aFile ensureDelete
		writeStreamDo: [ :aStream | aStream nextPutAll: theGoodBytes ].
	aWorkbench catalog scan.
	self assert: aWorkSession problems notes isEmpty.
	aWorkbench monitor probe: aWorkSession.
	self
		assert: (aWorkSession status label includesSubstring: 'session.json cannot be read') not.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchDescriptorReadExamples >> newerDescriptorFormatIsReadOnlyForTheWorkSession [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-2 / at user level: a work session whose session.json has a newer format is a problem row; it refuses operations that would write the descriptor, and the file stays as it was'>
	| aWorkSession aWorkbench aFile aDictionary aRow anOperation aBefore aWriteRaised |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aWorkbench := aWorkSession workbench.
	aFile := aWorkSession directory / 'session.json'.
	aDictionary := GtLCanonicalJson readFile: aFile.
	GtLFileFormatExamples new rewrite: aFile asFormat: 99.
	aBefore := aFile contents.
	aWorkbench refresh.
	aRow := aWorkbench workSessionNamed: aWorkSession name.
	self assert: aRow status state equals: GtLWorkSessionState descriptorProblem.
	self assert: (aRow status allows: #startImage) not.
	anOperation := aRow startImage.
	self assert: anOperation isRefused.
	aWriteRaised := [ aRow writeDescriptor.
		false ] on: Error do: [ :anError | true ].
	self assert: aWriteRaised.
	self assert: aFile contents equals: aBefore.
	^ aRow
]

{ #category : 'examples' }
GtLWorkbenchDescriptorReadExamples >> problemRowWithItsImageAliveOffersStopAndKill [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-23 as for Incomplete, a live image is never trapped in a Descriptor problem row: with its image process alive the row offers Stop image and Kill image; without it, Kill is refused'>
	| aWorkSession aStop |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	(aWorkSession directory / 'changes') ensureCreateDirectory.
	(aWorkSession directory / 'changes' / 'sent.json') ensureDelete
		writeStreamDo: [ :aStream | aStream nextPutAll: '{"formatVersion":1,"files":[{"na' ].
	aWorkSession workbench monitor probe: aWorkSession.
	self
		assert: aWorkSession status state
		equals: GtLWorkSessionState descriptorProblem.
	self assert: (aWorkSession status allows: #killImage).
	self assert: (aWorkSession status allows: #stopImage).
	self assert: (aWorkSession status allows: #startImage) not.
	aStop := aWorkSession stopImage.
	self assert: aStop isDone description: [ aStop summary ].
	aWorkSession workbench monitor probe: aWorkSession.
	self
		assert: aWorkSession status state
		equals: GtLWorkSessionState descriptorProblem.
	self
		assert: (aWorkSession status refusalReasonFor: #killImage)
		equals: 'its image process is not alive'.
	^ aStop
]

{ #category : 'examples' }
GtLWorkbenchDescriptorReadExamples >> renameIsNotOfferedWhereSessionJsonIsReadOnly [
	"A session.json of a newer format is never written over, so Rename, whose effect is written there, is not among the operations the row allows; a rename asked all the same is refused with the reason before it runs, so no failed operation with a pending undo is left."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-23 a work session whose session.json is read-only does not offer Rename: it is refused before it runs, and the file stays as it is'>
	| aWorkSession aFile aDictionary theBytes aRow anAnswer |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aFile := aWorkSession fileNamed: GtLWorkSessionDescriptor fileName.
	aDictionary := GtLCanonicalJson readFile: aFile.
	aDictionary
		at: GtLWorkSessionDescriptor jsonFormat versionKey
		put: GtLWorkSessionDescriptor jsonFormat version + 1.
	GtLCanonicalJson write: aDictionary toFile: aFile.
	theBytes := aFile contents.
	aWorkSession workbench refresh.
	aRow := aWorkSession workbench workSessionNamed: aWorkSession name.
	self assert: aRow descriptorFile isReadOnly.
	self assert: (aRow status allowedOperations includes: #rename) not.
	self assert: (aRow status allowedOperations includes: #delete).
	self
		assert: (aRow status refusalReasonFor: #rename)
		equals: 'its session.json is read-only: see the descriptor problem'.
	anAnswer := (aRow rename: 'Another title') reason.
	self assert: (anAnswer includesSubstring: 'its session.json is read-only').
	self
		assert: (aRow operations
				noneSatisfy: [ :each | each kindKey = #rename and: [ each isFailed ] ]).
	self assert: aFile contents equals: theBytes.
	^ aRow
]

{ #category : 'examples' }
GtLWorkbenchDescriptorReadExamples >> rescanKeepsTheConversationsOfAnUnchangedDescriptor [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-11.1 agent-workbench/rule-3 a rescan re-applies only a session.json that changed since it was read or written, so the conversations and their transcript readers stay; a changed one is applied again'>
	| aWorkSession aWorkbench aConversation theFacts |
	aWorkSession := GtLWorkbenchExamples new workSessionWithConversation.
	aWorkbench := aWorkSession workbench.
	aConversation := aWorkSession agent conversations first.
	aWorkbench refresh.
	theFacts := OrderedCollection new.
	theFacts add: aWorkSession agent conversations first == aConversation.
	aWorkSession directory / GtLWorkSessionDescriptor fileName
		writeStreamDo: [ :aStream | 
			aStream
				setToEnd;
				nextPutAll: ' ' ].
	aWorkbench refresh.
	theFacts
		add: aWorkSession agent conversations first == aConversation;
		add: aWorkSession agent conversations size.
	self assert: theFacts asArray equals: #(true false 1).
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchDescriptorReadExamples >> runningRowWithAnUnreadableDescriptorCanStillBeKilled [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-23 agent-workbench/client-1.3 a running row whose session.json turns unreadable stays Running and offers Stop image and Kill image; the kill writes no descriptor'>
	| aWorkSession aFile theTornBytes aKill aProcessService |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aProcessService := aWorkSession system host processes.
	aFile := self tearDescriptorOf: aWorkSession.
	theTornBytes := aFile contents.
	aWorkSession workbench catalog scan.
	aWorkSession workbench monitor probe: aWorkSession.
	self assert: aWorkSession status state equals: GtLWorkSessionState running.
	self
		assert: (aWorkSession status label includesSubstring: 'session.json cannot be read').
	self assert: (aWorkSession status allows: #stopImage).
	self assert: (aWorkSession status allows: #killImage).
	aKill := GtLWorkbenchExamples new confirmedRunOf: #killImage in: aWorkSession.
	self assert: aKill isDone description: [ aKill summary ].
	self assert: (aProcessService processesOfKind: #image) isEmpty.
	self assert: aFile contents equals: theTornBytes.
	^ aKill
]

{ #category : 'private' }
GtLWorkbenchDescriptorReadExamples >> tearDescriptorOf: aWorkSession [
	| aFile |
	aFile := aWorkSession directory / GtLWorkSessionDescriptor fileName.
	aFile ensureDelete
		writeStreamDo: [ :aStream | aStream nextPutAll: '{"formatVersion": 2, "name": "fix-the' ].
	^ aFile
]

{ #category : 'examples - strategies' }
GtLWorkbenchDescriptorReadExamples >> unresolvedNestedStrategyIsADescriptorProblem [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-1 agent-workbench/client-3.5 the spec''s unresolved check is transitive (subRecords): a copy plan or a pre-copy hook whose class is missing makes the row a descriptor problem with only Delete and Open folder, and the dictionaries are kept verbatim'>
	| aWorkbench aWorkSession aFile aDictionary aSource aReader aRow |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkSession := GtLWorkbenchAgentImageSourceExamples new
			stoppedCopyIn: aWorkbench.
	aFile := aWorkSession directory / 'session.json'.
	aDictionary := STONJSON fromString: aFile contents.
	aSource := ((aDictionary at: 'spec') at: 'image') at: 'source'.
	(aSource at: 'plan') at: 'class' put: 'GtLPlanOfAMissingPackage'.
	aSource
		at: 'preCopyHooks'
		put: {OrderedDictionary new
					at: 'class' put: 'GtLHookOfAMissingPackage';
					at: 'script' put: 'kept';
					yourself}.
	aFile
		ensureDelete;
		writeStreamDo: [ :aStream | aStream nextPutAll: (STONJSON toStringPretty: aDictionary) ].
	aReader := GtLWorkbench root: aWorkbench layout root system: aWorkbench system.
	aReader refresh.
	aRow := aReader workSessionNamed: aWorkSession name.
	self
		assert: (aRow spec unresolvedStrategies collect: [ :each | each missingClassName ])
				asArray
		equals: #('GtLPlanOfAMissingPackage' 'GtLHookOfAMissingPackage').
	self assert: aRow status state equals: GtLWorkSessionState descriptorProblem.
	self
		assert: aRow status allowedOperations
		equals: #(#delete #openFolder #rename).
	self
		assert: ((aRow spec imageSource asSpecDictionary at: 'preCopyHooks') first at: 'script')
		equals: 'kept'.
	^ aRow
]
