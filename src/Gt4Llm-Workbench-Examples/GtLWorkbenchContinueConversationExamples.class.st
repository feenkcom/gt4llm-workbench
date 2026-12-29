"
I test continuing a Claude Code conversation whose work session and agent folder are gone, from the Claude folder that kept its transcript.

- Listing ({{gtClass:GtLClaudeFolderConversations}}): the conversations of the request's Claude folder are read once per folder through the scheduler, the latest first, and include those of deleted folders. One unreadable folder leaves the others listed, and the list is read again after Refresh, Create and Delete.
- Choosing: the Conversations view, the Spotter, the Start card and the workbench's Actions menu open the New session form continuing a conversation, whose title follows the choice. The Spotter finds one by title, id or folder, and a pasted id by its file name, compared exactly also on a disk that ignores case.
- Refusals: only a Claude agent continues a conversation, and one that a work session has is refused and opens that work session.
- Create ({{gtClass:GtLClaudeConversationToContinue}}, {{gtMethod:GtLClaudeCodeAgentKind>>#importConversation:into:}}): before any process starts, the latest transcript and its subagents folder are copied into the project of the new agent folder, named as Claude Code names project folders, in Terminal and through ACP (where the other copies are set aside unless kept). In the recorded folder nothing is copied.
- Create's failures: a different transcript already there stops Create, a half-copied subagents folder is completed, and Retry brings the conversation in after a failure.
- Read back: the origin says how the conversation was brought in, and an origin of an unknown type or with a field of the wrong kind is kept as it is on disk. The workbench agent's launch continues a conversation too.

The fixture ({{gtMethod:GtLWorkbenchContinueConversationExamples>>#workbenchWithAConversationOfADeletedFolder}}) is a Claude folder in the workbench's memory file system, with a conversation of a deleted folder and one of a folder that exists; the operating system is fake and no agent runs. Only {{gtMethod:GtLWorkbenchContinueConversationExamples>>#pastedIdIsComparedExactlyOnACaseInsensitiveDisk}} needs a real disk: it uses a temporary folder and deletes it. Continuing a Codex conversation is in {{gtClass:GtLWorkbenchCodexSessionExamples}}.

{{gtExample:GtLWorkbenchContinueConversationExamples>>#profileConversationsListConversationsOfDeletedFolders|codeExpanded=false|previewExpanded=true|previewHeight=200}}

{{gtExample:GtLWorkbenchContinueConversationExamples>>#continuingAConversationCopiesItsTranscriptIntoTheNewAgentFolder|codeExpanded=false|previewExpanded=true|previewShow=#gtOverviewFor:|previewHeight=250}}
"
Class {
	#name : 'GtLWorkbenchContinueConversationExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-Agent',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Agent'
}

{ #category : 'fixtures' }
GtLWorkbenchContinueConversationExamples >> acpRequestContinuingIn: aWorkbench [
	| aRequest |
	aRequest := GtLWorkbenchAcpExamples new acpRequestIn: aWorkbench.
	aRequest
		continueConversation: (aRequest continuableConversations conversationWithId: self conversationId).
	^ aRequest
]

{ #category : 'fixtures' }
GtLWorkbenchContinueConversationExamples >> acpWorkbench [
	| anAcpExamples aWorkbench |
	anAcpExamples := GtLWorkbenchAcpExamples new.
	aWorkbench := anAcpExamples workbenchWithNpm: #installs.
	anAcpExamples acpImageOf: aWorkbench.
	self addConversationsTo: aWorkbench.
	^ aWorkbench
]

{ #category : 'fixtures' }
GtLWorkbenchContinueConversationExamples >> addConversationsTo: aWorkbench [
	"One conversation of a deleted folder, with the folder Claude Code keeps its subagents in, and one of a folder that exists."

	| aClaudeFolder aFile aLiveFolder |
	aClaudeFolder := aWorkbench agentHome / '.claude'.
	aFile := self
			writeConversation: self conversationId
			recordedIn: self deletedFolderPath
			titled: 'Debugger stack filter'
			into: aClaudeFolder.
	(aFile parent / self conversationId / 'subagents') ensureCreateDirectory.
	aFile parent / self conversationId / 'subagents' / 'agent-a1.jsonl'
		writeStreamDo: [ :aStream | 
			aStream
				nextPutAll: '{"type":"user"}';
				lf ].
	aLiveFolder := (aWorkbench agentHome / 'projects' / 'live')
			ensureCreateDirectory.
	self
		writeConversation: self liveConversationId
		recordedIn: aLiveFolder fullName
		titled: 'Live folder work'
		into: aClaudeFolder.
	^ aFile
]

{ #category : 'examples - Claude folder' }
GtLWorkbenchContinueConversationExamples >> claudeFolderNamesProjectsAsTheSessionStoreDoes [
	"The workbench names the project folder of a Claude Code conversation through gt4llm's session layer: every character but an ASCII letter or digit becomes -, as Claude Code named the project of a folder with a space, +, é and parentheses."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.11 the workbench and gt4llm''s session store name the project folder of a folder alike, so a transcript the workbench copies is the one the store finds'>
	| thePaths |
	thePaths := #('/work/project' '/tmp/a folder+with (parens)' '/tmp/café' 'C:\work\project' '/tmp/under_score.dot~tilde').
	self
		assert: (thePaths collect: [ :each | GtLClaudeFolder slugOfPath: each ])
		equals: #('-work-project' '-tmp-a-folder-with--parens-' '-tmp-caf-' 'C--work-project' '-tmp-under-score-dot-tilde').
	^ thePaths collect: [ :each | each -> (GtLClaudeFolder slugOfPath: each) ]
]

{ #category : 'examples' }
GtLWorkbenchContinueConversationExamples >> continuedConversationIsReadBackWithItsOrigin [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.11 a workbench image that scans the folder reads the continued conversation back with its origin, resolved by its type, and with what the list knew: the recorded folder was deleted, when the transcript was updated, and the transcript (a file of the workbench) the copy came from; an origin of a type this workbench does not know is kept as it is on disk'>
	| aWorkSession aSecond aScanned anOrigin aDictionary aConversation aRow |
	aWorkSession := self
			continuingAConversationCopiesItsTranscriptIntoTheNewAgentFolder.
	aSecond := GtLWorkbench
			root: aWorkSession workbench layout root
			system: aWorkSession workbench system.
	aSecond refresh.
	aScanned := aSecond workSessionNamed: aWorkSession name.
	anOrigin := aScanned agent currentConversation origin.
	self assert: anOrigin jsonType equals: 'claudeFolderConversation'.
	self assert: anOrigin conversationId equals: self conversationId.
	self assert: anOrigin directory equals: self deletedFolderPath.
	self assert: anOrigin isRecordedFolderDeleted.
	self assert: anOrigin updatedAt notNil.
	self assert: anOrigin transfer equals: #copied.
	self assert: anOrigin transferredAt equals: aWorkSession now.
	aRow := anOrigin overviewRows detect: [ :each | each label = 'Transcript' ].
	self assert: aRow object equals: (self originalIn: aWorkSession workbench).
	self
		assert: (anOrigin overviewRows detect: [ :each | each label = 'Recorded folder' ]) text
		equals: self deletedFolderPath , ' (folder deleted)'.
	aDictionary := aWorkSession agent currentConversation asDictionary copy.
	aDictionary
		at: 'origin'
		put: (Dictionary new
				at: 'type' put: 'example.otherStore';
				at: 'session' put: 'x1';
				yourself).
	aConversation := GtLAgentConversation
			fromDictionary: aDictionary
			in: aWorkSession workbench layout.
	self assert: aConversation origin isResolved not.
	self
		assert: (aConversation asDictionary at: 'origin')
		equals: (aDictionary at: 'origin').
	^ aScanned
]

{ #category : 'examples' }
GtLWorkbenchContinueConversationExamples >> continuingAConversationCopiesItsTranscriptIntoTheNewAgentFolder [
	<gtExample>
	<return: #GtLWorkSession>
	<gtLRequirement: 'agent-workbench/request-9.11 Create continuing a conversation of a deleted folder (Claude in Terminal) copies its transcript and subagents folder into the project of the new agent folder before any process starts, leaves the original where it was, records the conversation with the old id and its origin (type claudeFolderConversation), and launches claude --resume with that id'>
	| aWorkbench anOriginal theOriginalContents aRequest anOperation aWorkSession aConversation aCopy aDescriptor anOrigin aStepLabels |
	aWorkbench := self workbenchWithAConversationOfADeletedFolder.
	anOriginal := self originalIn: aWorkbench.
	theOriginalContents := anOriginal contents.
	aRequest := self requestContinuingIn: aWorkbench.
	self assert: aRequest title equals: 'Debugger stack filter'.
	self assert: aRequest validate isEmpty.
	anOperation := aWorkbench create: aRequest.
	self assert: anOperation isDone description: [ anOperation summary ].
	aStepLabels := (anOperation steps collect: [ :each | each label ]) asArray.
	self
		assert: (aStepLabels indexOf: 'Bring the conversation into the agent folder')
		equals: (aStepLabels indexOf: 'Create session folder') + 1.
	aWorkSession := anOperation workSession.
	aConversation := aWorkSession agent currentConversation.
	self assert: aWorkSession agent conversations size equals: 1.
	self assert: aConversation conversationId equals: self conversationId.
	aCopy := self copyIn: aWorkSession.
	self assert: aConversation transcriptFile equals: aCopy.
	self assert: aCopy contents equals: theOriginalContents.
	self assert: anOriginal contents equals: theOriginalContents.
	self
		assert: (aCopy parent / self conversationId / 'subagents' / 'agent-a1.jsonl') exists.
	self
		assert: ((aWorkSession
				fileNamed: 'launch-' , aWorkSession agent currentRun launchId , '.sh')
				contents includesSubstring: '--resume ''' , self conversationId , '''').
	aDescriptor := STONJSON
			fromString: (aWorkSession fileNamed: 'session.json') contents.
	anOrigin := (aDescriptor at: 'conversations') first at: 'origin'.
	self assert: (anOrigin at: 'type') equals: 'claudeFolderConversation'.
	self assert: (anOrigin at: 'transcript') equals: anOriginal fullName.
	self assert: (anOrigin at: 'directory') equals: self deletedFolderPath.
	self assert: (anOrigin at: 'recordedFolderDeleted').
	self assert: (anOrigin at: 'transfer') equals: 'copied'.
	self assert: (anOrigin includesKey: 'setAside') not.
	self
		assert: (aWorkSession overviewRows detect: [ :each | each label = 'Continued from' ])
				text
		equals: 'Debugger stack filter (' , self conversationId , '), recorded in '
				, self deletedFolderPath , ' (folder deleted)'.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchContinueConversationExamples >> continuingAConversationThroughAcpLoadsItInTheNewFolder [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.11 Create continuing a conversation through ACP copies its transcript into the new agent folder''s project and asks the agent image to load that id in the new agent folder (resume and directory); the adapter answers the same id, so the conversation keeps the copy as its transcript'>
	| aWorkbench aRequest anOperation aWorkSession aRun anAcpRequest aConversation |
	aWorkbench := self acpWorkbench.
	aRequest := self acpRequestContinuingIn: aWorkbench.
	self assert: aRequest validate isEmpty.
	anOperation := aWorkbench create: aRequest.
	self assert: anOperation isDone description: [ anOperation summary ].
	aWorkSession := anOperation workSession.
	aRun := aWorkSession agent currentRun.
	anAcpRequest := STONJSON
			fromString: (aWorkSession fileNamed: 'acp-' , aRun launchId , '.json') contents.
	self assert: (anAcpRequest at: 'resume') equals: self conversationId.
	self
		assert: (anAcpRequest at: 'directory')
		equals: aWorkSession agentFolder directory fullName.
	aConversation := aWorkSession agent currentConversation.
	self assert: aWorkSession agent conversations size equals: 1.
	self assert: aConversation identityMode equals: #captured.
	self assert: aConversation conversationId equals: self conversationId.
	self assert: aConversation transcriptFile equals: (self copyIn: aWorkSession).
	self assert: aConversation transcriptFile exists.
	self assert: aConversation origin transfer equals: #copied.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchContinueConversationExamples >> continuingThroughAcpSetsTheOtherTranscriptsAside [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.11 the ACP adapter replays the first copy of a conversation it finds by project folder name, so Create continuing through ACP renames every other <id>.jsonl of the Claude folder to <id>.superseded-<yyyymmdd-hhmm>.jsonl in its own folder, after the copy: nothing is deleted, the sidecar folder stays, the form notes it, and the origin records what was renamed'>
	| aWorkbench anOriginal theContents aRequest aWorkSession aRenamed anOrigin aDescriptor |
	aWorkbench := self acpWorkbench.
	anOriginal := self originalIn: aWorkbench.
	theContents := anOriginal contents.
	aRequest := self acpRequestContinuingIn: aWorkbench.
	self
		assert: (aRequest notes
				anySatisfy: [ :each | 
					each
						beginsWith: 'through ACP, Create renames the other transcripts of this conversation in /home/.claude to <id>.superseded-<time>.jsonl' ]).
	aWorkSession := (aWorkbench create: aRequest) workSession.
	aRenamed := anOriginal parent
			/ (self conversationId , '.superseded-'
					, (GtLIdGenerator stampOf: aWorkSession now) , '.jsonl').
	self assert: anOriginal exists not.
	self assert: aRenamed contents equals: theContents.
	self
		assert: (anOriginal parent / self conversationId / 'subagents') isDirectory.
	self assert: (self copyIn: aWorkSession) contents equals: theContents.
	anOrigin := aWorkSession agent currentConversation origin.
	self assert: anOrigin transcript equals: anOriginal fullName.
	self
		assert: anOrigin setAside
		equals: {anOriginal fullName -> aRenamed fullName}.
	aDescriptor := STONJSON
			fromString: (aWorkSession fileNamed: 'session.json') contents.
	self
		assert: (((aDescriptor at: 'conversations') first at: 'origin') at: 'setAside')
		equals: {Dictionary new
					at: 'transcript' put: anOriginal fullName;
					at: 'renamedTo' put: aRenamed fullName;
					yourself}.
	self
		assert: ((GtLClaudeFolder on: aWorkbench agentHome / '.claude')
				transcriptsOf: self conversationId)
		equals: {self copyIn: aWorkSession}.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchContinueConversationExamples >> conversationContinuedInItsRecordedFolderStaysInPlace [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.11 a new agent folder named as the deleted one, in the same Claude folder, finds the conversation where it is: nothing is copied and the origin says it was continued where it was'>
	| aWorkbench aRequest anOriginal aWorkSession |
	aWorkbench := self workbenchWithAConversationOfADeletedFolder.
	aRequest := self requestContinuingIn: aWorkbench.
	aRequest folderName: 'fix-the-debugger'.
	anOriginal := self originalIn: aWorkbench.
	aWorkSession := (aWorkbench create: aRequest) workSession.
	self
		assert: aWorkSession agentFolder directory fullName
		equals: self deletedFolderPath.
	self
		assert: aWorkSession agent currentConversation transcriptFile
		equals: anOriginal.
	self
		assert: aWorkSession agent currentConversation origin transfer
		equals: #inPlace.
	self
		assert: (aWorkSession agent currentConversation origin transferText
				beginsWith: 'continued where it was').
	self assert: anOriginal parent files size equals: 1.
	^ aWorkSession
]

{ #category : 'fixtures' }
GtLWorkbenchContinueConversationExamples >> conversationId [
	^ 'c0ffee00-1111-2222-3333-444455556666'
]

{ #category : 'examples' }
GtLWorkbenchContinueConversationExamples >> conversationOfAWorkSessionIsNotContinuedTwice [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.11 agent-workbench/request-11.1 a conversation a work session of the workbench has is refused for a new one, which names that session to continue it in, and says that its agent run is alive when it is; the Spotter names that session beside it, and acting on it opens that work session instead of filling the form'>
	| aWorkSession aWorkbench aRequest theConversations aConversation aForm anElement theSpawned |
	aWorkSession := self
			continuingAConversationCopiesItsTranscriptIntoTheNewAgentFolder.
	aWorkbench := aWorkSession workbench.
	aRequest := self requestIn: aWorkbench.
	theConversations := aRequest continuableConversations.
	aConversation := (theConversations
			conversationsOfDeletedFoldersOnly: false
			matching: '') detect: [ :each | each conversationId = self conversationId ].
	self
		assert: (theConversations ownerTextOf: aConversation)
		equals: 'continue it in ' , aWorkSession name.
	self
		assert: (((self spotterSearchOf: theConversations for: 'Debugger')
				at: 'Conversations by title') first
				endsWith: ' · continue it in ' , aWorkSession name).
	self assert: (theConversations objectToOpenFor: aConversation) == aWorkSession.
	aForm := GtLWorkSessionRequestElement new request: aRequest.
	anElement := BlElement new.
	anElement
		when: GtPhlowObjectToSpawn
		do: [ :anEvent | theSpawned := anEvent object ].
	aForm conversationField chooseConversationFrom: aConversation in: anElement.
	self assert: theSpawned == aWorkSession.
	self assert: aRequest conversationToContinue isNil.
	aRequest continueConversation: aConversation.
	self
		assert: (aRequest validate collect: [ :each | each printString ]) asArray
		equals: {'Conversation: the work session ' , aWorkSession name
					, ' has this conversation, and its agent run is alive: continue it in '
					, aWorkSession name}.
	^ aRequest
]

{ #category : 'examples' }
GtLWorkbenchContinueConversationExamples >> conversationOfAnotherClaudeFolderIsCopiedIntoTheSetupsFolder [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.11 a conversation chosen before the Claude folder is changed to another is copied into the setup''s folder, and the form says so'>
	| aWorkbench aRequest aWorkSession |
	aWorkbench := self workbenchWithAConversationOfADeletedFolder.
	aRequest := self requestContinuingIn: aWorkbench.
	self assert: (aRequest claudeFolder: '~/.claude-own') lastRefusal isNil.
	self assert: aRequest validate isEmpty.
	self
		assert: (aRequest notes
				includes: 'the conversation is in the Claude folder /home/.claude: Create copies it into /home/.claude-own, the folder of this session').
	aWorkSession := (aWorkbench create: aRequest) workSession.
	self
		assert: aWorkSession agent currentConversation transcriptFile
		equals: aWorkbench agentHome / '.claude-own' / 'projects'
				/ (GtLClaudeFolder slugOf: aWorkSession agentFolder directory)
				/ (self conversationId , '.jsonl').
	self assert: aWorkSession agent currentConversation transcriptFile exists.
	self
		assert: aWorkSession agent currentConversation origin claudeFolder
		equals: '/home/.claude'.
	self assert: (self originalIn: aWorkbench) exists.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchContinueConversationExamples >> conversationsListedAreThoseOfTheSetupsClaudeFolder [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.11 the conversations listed are those of the request''s Claude setup''s folder: Claude''s default, or the one the request chooses; an agent kind that continues no conversation has none'>
	| aWorkbench aRequest |
	aWorkbench := self workbenchWithAConversationOfADeletedFolder.
	aRequest := self requestIn: aWorkbench.
	self
		assert: aRequest continuableConversations claudeFolder
		equals: aWorkbench agentHome / '.claude'.
	self
		assert: (aRequest claudeFolder: '~/.claude-own') lastRefusal isNil.
	self
		assert: aRequest continuableConversations claudeFolder
		equals: aWorkbench agentHome / '.claude-own'.

	self
		assert: (GtLScriptAgentKind new continuableConversationsFor: aRequest) isNil.
	^ aRequest
]

{ #category : 'fixtures' }
GtLWorkbenchContinueConversationExamples >> conversationsOf: aWorkbench [
	"The conversations of the Claude folder a request of the default profile uses: the agent home's .claude."

	^ (self requestIn: aWorkbench) continuableConversations
]

{ #category : 'examples' }
GtLWorkbenchContinueConversationExamples >> conversationsViewListsAndOpensTheFormContinuingOne [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.11 agent-workbench/request-11.1 the Conversations view of the Claude folder lists every conversation, the latest first, with its recorded folder and the work session that has it; a row opens the workbench''s New session form continuing it; the toolbar''s Spotter searches them as the form does'>
	| aWorkbench theConversations aScripter theCells aDraft |
	aWorkbench := self workbenchWithAConversationOfADeletedFolder.
	theConversations := self conversationsOf: aWorkbench.
	aScripter := GtLWorkbenchScripterExamples new
			scripterOn: (GtInspectorTool forObject: theConversations)
			model: theConversations
			extent: 1200 @ 500.
	theCells := ((aScripter element query // BrColumnedList) anyOne query
			// BrLabel) all collect: [ :each | each text asString ].
	self
		assert: (theCells indexOf: theConversations conversations first title)
				< (theCells indexOf: theConversations conversations last title).
	self
		assert: (#('Debugger stack filter' 'Live folder work')
				allSatisfy: [ :each | theCells includes: each ]).
	self assert: (theCells includes: self deletedFolderPath).
	self
		assert: (aScripter element query // GtSpotterObjectActionSearchId) all notEmpty.
	aDraft := theConversations
			objectToOpenFor: (theConversations conversationWithId: self conversationId).
	self assert: aDraft == aWorkbench newSessionDraft.
	self
		assert: aDraft conversationToContinue conversationId
		equals: self conversationId.
	self assert: aDraft title equals: 'Debugger stack filter'.
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'fixtures' }
GtLWorkbenchContinueConversationExamples >> copyIn: aWorkSession [
	"Where Create copies the conversation: the project of the new agent folder."

	^ aWorkSession workbench agentHome / '.claude' / 'projects'
		/ (GtLClaudeFolder slugOf: aWorkSession agentFolder directory)
		/ (self conversationId , '.jsonl')
]

{ #category : 'examples' }
GtLWorkbenchContinueConversationExamples >> createCopiesTheLatestTranscriptAtThatTime [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.11 Create copies the latest transcript of the conversation when it runs, not the one listed or chosen earlier: turns made since in another copy are not lost'>
	| aWorkbench aRequest aChosen aLatest aWorkSession |
	aWorkbench := self workbenchWithAConversationOfADeletedFolder.
	aRequest := self requestIn: aWorkbench.
	aChosen := ((self conversationsOf: aWorkbench)
			conversationsOfDeletedFoldersOnly: true
			matching: '') first.
	aRequest continueConversation: aChosen.
	self assert: aChosen transcript equals: (self originalIn: aWorkbench) fullName.
	aLatest := self
			writeLaterCopyOf: (self originalIn: aWorkbench)
			named: '-continued-since'.
	aWorkSession := (aWorkbench create: aRequest) workSession.
	self
		assert: aWorkSession agent currentConversation transcriptFile contents
		equals: aLatest contents.
	self
		assert: aWorkSession agent currentConversation origin transcript
		equals: aLatest fullName.
	^ aWorkSession
]

{ #category : 'fixtures' }
GtLWorkbenchContinueConversationExamples >> deletedFolderPath [
	"An agent folder of a workbench that was deleted with its Claude conversation left behind."

	^ '/workbench/agents/fix-the-debugger'
]

{ #category : 'examples' }
GtLWorkbenchContinueConversationExamples >> existingSidecarFolderIsCompleted [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.11 a sidecar folder of the conversation already at the target, as a copy that stopped midway leaves it, keeps the files it has and is completed with the files it misses; a file there that differs stops Create, which copies nothing'>
	| aWorkbench aRequest aSourceSidecar aTargetSidecar anOperation |
	aWorkbench := self workbenchWithAConversationOfADeletedFolder.
	aSourceSidecar := aWorkbench agentHome / '.claude' / 'projects'
			/ '-workbench-agents-fix-the-debugger' / self conversationId.
	aSourceSidecar / 'subagents' / 'agent-a2.jsonl'
		writeStreamDo: [ :aStream | 
			aStream
				nextPutAll: '{"type":"assistant"}';
				lf ].
	aTargetSidecar := aWorkbench agentHome / '.claude' / 'projects'
			/ '-workbench-agents-fix-again' / self conversationId.
	(aTargetSidecar / 'subagents') ensureCreateDirectory.
	aSourceSidecar / 'subagents' / 'agent-a1.jsonl'
		copyTo: aTargetSidecar / 'subagents' / 'agent-a1.jsonl'.
	aRequest := self requestContinuingIn: aWorkbench.
	aRequest folderName: 'fix-again'.
	self assert: (aWorkbench create: aRequest) isDone.
	self
		assert: (aTargetSidecar / 'subagents' / 'agent-a1.jsonl') contents
		equals: '{"type":"user"}' , String lf.
	self
		assert: (aTargetSidecar / 'subagents' / 'agent-a2.jsonl') contents
		equals: '{"type":"assistant"}' , String lf.
	self assert: (aTargetSidecar parent / (self conversationId , '.jsonl')) exists.
	aWorkbench := self workbenchWithAConversationOfADeletedFolder.
	aRequest := self requestContinuingIn: aWorkbench.
	aRequest folderName: 'fix-once-more'.
	aTargetSidecar := (aWorkbench agentHome / '.claude' / 'projects'
			/ '-workbench-agents-fix-once-more' / self conversationId / 'subagents')
			ensureCreateDirectory.
	aTargetSidecar / 'agent-a1.jsonl'
		writeStreamDo: [ :aStream | aStream nextPutAll: 'other' ].
	anOperation := aWorkbench create: aRequest.
	self
		assert: anOperation failedStep message
		equals: 'another file is at ' , (aTargetSidecar / 'agent-a1.jsonl') fullName
				, ': nothing was copied'.
	self
		assert: (aTargetSidecar parent parent / (self conversationId , '.jsonl')) exists not.
	^ anOperation
]

{ #category : 'examples' }
GtLWorkbenchContinueConversationExamples >> importRefusesWhenAnotherTranscriptHasThatName [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.11 a different, older transcript already where the copy goes is never replaced: the step that brings the conversation into the agent folder fails before any process starts, the file stays as it was, and the work session keeps the conversation to bring in'>
	| aWorkbench aRequest anOther anOriginal anOperation |
	aWorkbench := self workbenchWithAConversationOfADeletedFolder.
	aRequest := self requestContinuingIn: aWorkbench.
	aRequest folderName: 'fix-again'.
	anOther := self otherTranscriptAtFixAgainIn: aWorkbench.
	anOriginal := self originalIn: aWorkbench.
	anOriginal
		writeStreamDo: [ :aStream | aStream nextPutAll: anOriginal contents ].
	self assert: aRequest validate isEmpty.
	anOperation := aWorkbench create: aRequest.
	self assert: anOperation isDone not.
	self
		assert: anOperation failedStep label
		equals: 'Bring the conversation into the agent folder'.
	self
		assert: anOperation failedStep message
		equals: 'another transcript is at ' , anOther fullName , ': nothing was copied'.
	self assert: aWorkbench system host processes processes isEmpty.
	self assert: anOther contents equals: '{"type":"user"}' , String lf.
	self assert: anOperation workSession agent conversations size equals: 1.
	self assert: anOperation workSession agent conversations first isAwaitingImport.
	self assert: anOperation workSession agent currentConversation isNil.
	^ anOperation
]

{ #category : 'examples' }
GtLWorkbenchContinueConversationExamples >> keepingTheOriginalTranscriptLeavesItThroughAcp [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.11 Keep the other transcripts (keepsOriginalTranscript) leaves the original where it is through ACP; Terminal never renames it'>
	| aWorkbench aRequest aWorkSession |
	aWorkbench := self acpWorkbench.
	aRequest := self acpRequestContinuingIn: aWorkbench.
	aRequest keepsOriginalTranscript: true.
	self assert: aRequest setsAsideOtherTranscripts not.
	aWorkSession := (aWorkbench create: aRequest) workSession.
	self assert: (self originalIn: aWorkbench) exists.
	self assert: aWorkSession agent currentConversation origin setAside isEmpty.
	self
		assert: aWorkSession agent currentConversation origin keepsOriginalTranscript.
	self
		assert: (self requestContinuingIn: self workbenchWithAConversationOfADeletedFolder)
				setsAsideOtherTranscripts not.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchContinueConversationExamples >> latestOfSeveralCopiesIsContinued [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.11 a conversation continued in an earlier work session has a copy in that session''s project too: the list and a pasted id both take the latest copy, the form names the older ones, and Create copies the latest'>
	| aWorkbench anOriginal aLatest aConversation theConversations aRequest aContinued |
	aWorkbench := self workbenchWithAConversationOfADeletedFolder.
	anOriginal := self originalIn: aWorkbench.
	aLatest := self writeLaterCopyOf: anOriginal named: '-a-copy'.
	theConversations := self conversationsOf: aWorkbench.
	aConversation := theConversations conversationWithId: self conversationId.
	self assert: aConversation transcript equals: aLatest fullName.
	self assert: aConversation otherTranscripts equals: {anOriginal fullName}.
	self
		assert: (theConversations conversations
				detect: [ :each | each conversationId = self conversationId ]) transcript
		equals: aLatest fullName.
	aRequest := self requestIn: aWorkbench.
	aRequest continueConversation: aConversation.
	self
		assert: (aRequest notes
				includes: '1 older copy of this conversation is in other projects of the Claude folder: Create copies the latest, '
						, aLatest fullName).
	aContinued := (aWorkbench create: aRequest) workSession agent
			currentConversation.
	self assert: aContinued transcriptFile contents equals: aLatest contents.
	^ aContinued
]

{ #category : 'examples' }
GtLWorkbenchContinueConversationExamples >> listIsReadAgainAfterCreateAndDelete [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.11 the list of the Claude folder is read again after a Create that brought a conversation in, so it knows the new copy, and after a Delete, so a conversation of the deleted agent folder is one of a deleted folder at once'>
	| aWorkbench theConversations aWorkSession aListed anId |
	aWorkbench := self workbenchWithAConversationOfADeletedFolder.
	theConversations := self conversationsOf: aWorkbench.
	self assert: theConversations conversations size equals: 2.
	aWorkSession := (aWorkbench create: (self requestContinuingIn: aWorkbench))
			workSession.
	aListed := theConversations conversations
			detect: [ :each | each conversationId = self conversationId ].
	self
		assert: (aListed otherTranscripts copyWith: aListed transcript) asSet
		equals: {(self copyIn: aWorkSession) fullName.
				(self originalIn: aWorkbench) fullName} asSet.
	anId := 'abcdef00-1111-2222-3333-444455556666'.
	self
		writeConversation: anId
		recordedIn: aWorkSession agentFolder directory fullName
		titled: 'Made in the work session'
		into: aWorkbench agentHome / '.claude'.
	theConversations refresh.
	self
		assert: ((theConversations conversationsOfDeletedFoldersOnly: true matching: '')
				noneSatisfy: [ :each | each conversationId = anId ]).
	self assert: aWorkSession stopAgent isDone.
	self assert: aWorkSession stopImage isDone.
	self assert: aWorkSession deleteWithAgentFolder isDone.
	self
		assert: ((theConversations conversationsOfDeletedFoldersOnly: true matching: '')
				anySatisfy: [ :each | each conversationId = anId ]).
	^ theConversations
]

{ #category : 'fixtures' }
GtLWorkbenchContinueConversationExamples >> liveConversationId [
	^ 'beef0000-1111-2222-3333-444455556666'
]

{ #category : 'examples' }
GtLWorkbenchContinueConversationExamples >> oneUnreadableFolderLeavesTheOthersListed [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.11 agent-workbench/request-11.1 a project folder that cannot be listed is a read problem with its reason, the conversations of the other folders are listed, and the Spotter of the conversations lists the problem after them; a read that fails leaves an empty list with the reason, and showing it again starts no new read'>
	| aWorkbench aStore aClaudeFolder theConversations aScheduler |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aScheduler := GtLRecordingScheduler new.
	aWorkbench system scheduler: aScheduler.
	aStore := GtLUnlistableFolderMemoryStore new.
	aClaudeFolder := (FileSystem store: aStore) / 'claude'.
	self
		writeConversation: self conversationId
		recordedIn: self deletedFolderPath
		titled: 'Debugger stack filter'
		into: aClaudeFolder.
	(aClaudeFolder / 'projects' / 'locked') ensureCreateDirectory.
	aStore beUnlistable: (aClaudeFolder / 'projects' / 'locked') path.
	theConversations := GtLClaudeFolderConversations
			workbench: aWorkbench
			claudeFolder: aClaudeFolder.
	self
		assert: (theConversations conversations collect: [ :each | each title ]) asArray
		equals: #('Debugger stack filter').
	self
		assert: theConversations readProblems
		equals: #('/claude/projects/locked: cannot be listed (FileException)').
	self
		assert: (self spotterSearchOf: theConversations for: '') keys asArray
		equals: #('Conversations by title' 'Read problems').
	self
		assert: ((self spotterSearchOf: theConversations for: '') at: 'Read problems')
		equals: theConversations readProblems.
	aStore beUnreadable: (aClaudeFolder / 'projects') path.
	theConversations := GtLClaudeFolderConversations
			workbench: aWorkbench
			claudeFolder: aClaudeFolder.
	self assert: theConversations conversations isEmpty.
	self assert: theConversations isRead.
	self
		assert: (theConversations readProblems first
				beginsWith: 'the read failed: FileException').
	theConversations conversations.
	self assert: aScheduler processNames size equals: 2.
	^ theConversations
]

{ #category : 'examples' }
GtLWorkbenchContinueConversationExamples >> onlyAClaudeAgentContinuesAClaudeConversation [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.11 only an agent kind that can import the conversation continues it: No agent drops the conversation to continue (the request starts none), another agent kind cannot continue a Claude Code conversation and lists none, and its import refuses'>
	| aWorkbench aRequest aConversation aScriptKind |
	aWorkbench := self workbenchWithAConversationOfADeletedFolder.
	aRequest := self requestContinuingIn: aWorkbench.
	aConversation := aRequest conversationToContinue.
	aRequest useNoAgent.
	self assert: aRequest isContinuingAConversation not.
	self assert: aRequest conversationToContinue isNil.
	self assert: aRequest validate isEmpty.
	aScriptKind := GtLScriptAgentKind new.
	self assert: (aScriptKind canContinue: aConversation) not.
	self assert: (GtLClaudeCodeAgentKind new canContinue: aConversation).
	self assert: (aScriptKind continuableConversationsFor: aRequest) isNil.
	self
		assert: ([ aScriptKind importConversation: aConversation into: nil ]
				on: Error
				do: [ :anError | anError messageText ])
		equals: aScriptKind label , ' cannot continue a conversation of Claude Code'.
	^ aRequest
]

{ #category : 'examples' }
GtLWorkbenchContinueConversationExamples >> originWithAFieldOfTheWrongKindIsKeptWithItsReason [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.11 an origin with a field of the wrong kind, as a hand edit or another writer may leave, is kept as it is on disk with the reason, as every record its class cannot read: the work session stays readable and its transcript is not taken for one still to bring in'>
	| aWorkSession aDictionary anOrigin aConversation |
	aWorkSession := self
			continuingAConversationCopiesItsTranscriptIntoTheNewAgentFolder.
	aDictionary := aWorkSession agent currentConversation asDictionary copy.
	anOrigin := (aDictionary at: 'origin') copy.
	anOrigin
		at: 'at' put: 'yesterday';
		at: 'transfer' put: 42;
		at: 'title' put: 42;
		at: 'updatedAt' put: #(1 2);
		at: 'recordedFolderDeleted' put: 'yes'.
	aDictionary at: 'origin' put: anOrigin.
	aConversation := GtLAgentConversation
			fromDictionary: aDictionary
			in: aWorkSession workbench layout.
	self assert: aConversation origin isResolved not.
	self assert: aConversation origin reason equals: #unreadable.
	self
		assert: aConversation origin problem
		equals: 'conversationOrigin ''claudeFolderConversation'' cannot be read: title is not a string: 42'.
	self assert: aConversation isAwaitingImport not.
	self
		assert: (aConversation asDictionary at: 'origin') associations asSet
		equals: anOrigin associations asSet.
	^ aConversation
]

{ #category : 'fixtures' }
GtLWorkbenchContinueConversationExamples >> originalIn: aWorkbench [
	^ aWorkbench agentHome / '.claude' / 'projects'
		/ '-workbench-agents-fix-the-debugger' / (self conversationId , '.jsonl')
]

{ #category : 'fixtures' }
GtLWorkbenchContinueConversationExamples >> otherTranscriptAtFixAgainIn: aWorkbench [
	"A file of the conversation's name where Create would copy it for the folder name fix-again."

	| anOther |
	anOther := aWorkbench agentHome / '.claude' / 'projects'
			/ '-workbench-agents-fix-again' / (self conversationId , '.jsonl').
	anOther parent ensureCreateDirectory.
	anOther
		writeStreamDo: [ :aStream | 
			aStream
				nextPutAll: '{"type":"user"}';
				lf ].
	^ anOther
]

{ #category : 'examples' }
GtLWorkbenchContinueConversationExamples >> pastedIdIsComparedExactlyOnACaseInsensitiveDisk [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.11 a pasted id is compared exactly with the transcript names, also on a disk that ignores case (macOS): the same id in other letters is not the conversation'>
	| aFolder aProject |
	aFolder := (FileLocator temp / ('gtl-claude-' , UUID new asString36))
			asFileReference ensureCreateDirectory.
	^ [ aProject := (aFolder / 'projects' / '-a-folder') ensureCreateDirectory.
	aProject / (self conversationId , '.jsonl')
		writeStreamDo: [ :aStream | aStream nextPutAll: '{}' ].
	self
		assert: ((GtLClaudeFolder on: aFolder) transcriptsOf: self conversationId asUppercase)
				isEmpty.
	self
		assert: ((GtLClaudeFolder on: aFolder) transcriptsOf: self conversationId)
		equals: {aProject / (self conversationId , '.jsonl')}.
	aFolder fullName ] ensure: [ aFolder deleteAll ]
]

{ #category : 'examples' }
GtLWorkbenchContinueConversationExamples >> pastedIdIsLookedUpByItsFileName [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.11 a pasted conversation id is found by its file name in the Claude folder''s projects, without reading the whole folder, and makes an earlier Create plan stale; an id that is not there, or is not an id, is refused; continuing without a conversation asks for one, and a new conversation needs none'>
	| aWorkbench aRequest theConversations aDigest |
	aWorkbench := self workbenchWithAConversationOfADeletedFolder.
	aRequest := self requestIn: aWorkbench.
	aRequest continueAConversation.
	self
		assert: (aRequest validate collect: [ :each | each text ]) asArray
		equals: #('choose the conversation to continue, or paste its id').
	aDigest := aRequest planDigest.
	aRequest continueConversationWithId: '  ' , self conversationId , ' '.
	self assert: aRequest planDigest ~= aDigest.
	theConversations := aRequest continuableConversations.
	self assert: theConversations isRead not.
	self
		assert: aRequest conversationToContinue title
		equals: 'Debugger stack filter'.
	self assert: aRequest conversationToContinue isRecordedFolderDeleted.
	self assert: aRequest validate isEmpty.
	aRequest continueConversationWithId: 'feed-0000'.
	self
		assert: (aRequest validate collect: [ :each | each text ]) asArray
		equals: #('the Claude folder /home/.claude has no conversation feed-0000').
	aRequest continueConversationWithId: self conversationId asUppercase.
	self
		assert: (aRequest validate collect: [ :each | each text ]) asArray
		equals: {'the Claude folder /home/.claude has no conversation '
					, self conversationId asUppercase}.
	aRequest continueConversationWithId: '../../etc/passwd'.
	self
		assert: (aRequest validate collect: [ :each | each text ]) asArray
		equals: #('a conversation id has only letters, digits and -: ''../../etc/passwd''').
	aRequest startANewConversation.
	self assert: aRequest conversationToContinue isNil.
	self assert: aRequest validate isEmpty.
	self assert: theConversations isRead not.
	^ aRequest
]

{ #category : 'examples' }
GtLWorkbenchContinueConversationExamples >> profileConversationsListConversationsOfDeletedFolders [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.11 the conversations of the request''s Claude folder are read with gt4llm''s GtLClaudeCodeStoredSession, through the workbench''s scheduler and once per folder; every one is listed, the latest first, and asking for those of deleted folders only keeps the one whose recorded folder is deleted; none has a work session yet'>
	| aWorkbench aScheduler theConversations aConversation |
	aWorkbench := self workbenchWithAConversationOfADeletedFolder.
	aScheduler := GtLRecordingScheduler new.
	aWorkbench system scheduler: aScheduler.
	theConversations := self conversationsOf: aWorkbench.
	self
		assert: theConversations claudeFolder
		equals: aWorkbench agentHome / '.claude'.
	self assert: theConversations isRead not.
	self
		assert: (theConversations conversationsOfDeletedFoldersOnly: true matching: '') size
		equals: 1.
	self
		assert: aScheduler processNames asArray
		equals: #('GtL read of the Claude folder /home/.claude').
	aConversation := (theConversations
			conversationsOfDeletedFoldersOnly: true
			matching: '') first.
	self assert: aConversation conversationId equals: self conversationId.
	self assert: aConversation title equals: 'Debugger stack filter'.
	self assert: aConversation directory equals: self deletedFolderPath.
	self assert: aConversation isRecordedFolderDeleted.
	self
		assert: aConversation recordedFolderText
		equals: self deletedFolderPath , ' (folder deleted)'.
	self assert: (theConversations ownerTextOf: aConversation) isEmpty.
	self
		assert: ((theConversations conversationsOfDeletedFoldersOnly: false matching: '')
				collect: [ :each | each title ]) asSet
		equals: #('Debugger stack filter' 'Live folder work') asSet.
	self assert: theConversations readProblems isEmpty.
	self assert: (self conversationsOf: aWorkbench) == theConversations.
	self assert: aScheduler processNames size equals: 1.
	theConversations refresh.
	self assert: aScheduler processNames size equals: 2.
	^ theConversations
]

{ #category : 'fixtures' }
GtLWorkbenchContinueConversationExamples >> readOnlyWorkbenchImageOn: aWorkbench [
	"A second workbench image on the root while aWorkbench holds the lease."

	| aSecond |
	self assert: aWorkbench lease acquire.
	aSecond := GtLWorkbenchExamples new secondWorkbenchImageOn: aWorkbench.
	aSecond lease acquire.
	self assert: aSecond isReadOnly.
	^ aSecond
]

{ #category : 'examples' }
GtLWorkbenchContinueConversationExamples >> refreshDuringAReadReadsAgainAfterIt [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.11 a Refresh asked while the Claude folder is being read is not dropped: the folder is read again when that read ends, so what changed during the read is listed'>
	| aWorkbench aScheduler theConversations |
	aWorkbench := self workbenchWithAConversationOfADeletedFolder.
	aScheduler := GtLDeferringScheduler new.
	aWorkbench system scheduler: aScheduler.
	theConversations := self conversationsOf: aWorkbench.
	theConversations refresh.
	self assert: theConversations isReading.
	theConversations refresh.
	self assert: aScheduler processNames size equals: 1.
	aScheduler runPending.
	self assert: aScheduler processNames size equals: 2.
	self assert: theConversations isReading not.
	self assert: theConversations conversations size equals: 2.
	^ theConversations
]

{ #category : 'fixtures' }
GtLWorkbenchContinueConversationExamples >> requestContinuingIn: aWorkbench [
	| aRequest |
	aRequest := self requestIn: aWorkbench.
	aRequest
		continueConversation: (aRequest continuableConversations conversationWithId: self conversationId).
	^ aRequest
]

{ #category : 'fixtures' }
GtLWorkbenchContinueConversationExamples >> requestIn: aWorkbench [
	^ (GtLWorkbenchExamples new requestIn: aWorkbench)
		title: '';
		yourself
]

{ #category : 'examples' }
GtLWorkbenchContinueConversationExamples >> retryAfterAFailedImportBringsTheConversationIn [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.11 Retry after a failed import brings the conversation into the agent folder before it starts the image, so the work session continues it'>
	| anOperation aWorkSession anOther aRetry |
	anOperation := self importRefusesWhenAnotherTranscriptHasThatName.
	aWorkSession := anOperation workSession.
	anOther := self copyIn: aWorkSession.
	anOther delete.
	aRetry := aWorkSession retry.
	self assert: aRetry isDone description: [ aRetry summary ].
	self
		assert: (aRetry steps collect: [ :each | each label ]) first
		equals: 'Bring the conversation into the agent folder'.
	self assert: aWorkSession agent conversations size equals: 1.
	self
		assert: aWorkSession agent currentConversation conversationId
		equals: self conversationId.
	self assert: aWorkSession agent currentConversation origin isBroughtIn.
	self
		assert: aWorkSession agent currentConversation transcriptFile contents
		equals: (self originalIn: aWorkSession workbench) contents.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchContinueConversationExamples >> slugIsTheProjectFolderNameClaudeCodeGives [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.11 agent-workbench/client-6.7 the project folder a conversation is copied into is named as Claude Code names it, so Claude finds the copy: every character of the folder path but an ASCII letter or digit becomes -'>
	| aFileSystem |
	aFileSystem := FileSystem memory.
	self
		assert: (GtLClaudeFolder slugOf: aFileSystem / 'Users' / 'me' / 'gt' / 'slug test+é(1)')
		equals: '-Users-me-gt-slug-test---1-'.
	self
		assert: (GtLClaudeFolder slugOf: aFileSystem / 'Users' / 'me' / 'work_bench.1' / 'agents' / 'session-x')
		equals: '-Users-me-work-bench-1-agents-session-x'.
	^ aFileSystem
]

{ #category : 'examples' }
GtLWorkbenchContinueConversationExamples >> spotterReadsTheFolderAgainWhenItOpens [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.11 agent-workbench/request-11.1 the list a workbench image read before the user deleted a folder or wrote a conversation is not shown stale: the form''s Spotter reads the Claude folder again each time it opens, and its first search lists what the read found'>
	| aWorkbench aRequest aScripter theScripting |
	aWorkbench := self workbenchWithAConversationOfADeletedFolder.
	aRequest := self requestIn: aWorkbench.
	self
		assert: (aRequest continuableConversations conversations collect: [ :each | each title ])
				asSet
		equals: #('Debugger stack filter' 'Live folder work') asSet.
	self
		writeConversation: 'abcdef00-1111-2222-3333-444455556666'
		recordedIn: '/workbench/agents/gone-too'
		titled: 'Written since'
		into: aWorkbench agentHome / '.claude'.
	theScripting := GtLWorkbenchScripterExamples new.
	aScripter := GtLWorkbenchRequestFormExamples new scripterOnFormOf: aRequest.
	theScripting click: #continueConversationSearch in: aScripter.
	self
		assert: (theScripting
				pulse: aScripter
				until: [ (theScripting spotterRowsIn: aScripter) size = 3 ]).
	self
		assert: ((theScripting spotterRowsIn: aScripter)
				anySatisfy: [ :each | each beginsWith: 'Written since' ]).
	theScripting assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'support' }
GtLWorkbenchContinueConversationExamples >> spotterSearchOf: anObject for: aString [
	"What the Spotter of anObject lists for aString: the searches that find something, by their title in their order, with the text of each row."

	| aStep theResults |
	aStep := (GtSpotter on: anObject) steps first.
	aStep searchQuery: aString.
	theResults := OrderedDictionary new.
	aStep createSearchResultsStream toArray wait
		do: [ :each | 
			| theRows |
			theRows := each value toArray wait
					collect: [ :aCandidate | (each key itemNameFor: aCandidate item) asString ].
			theRows ifNotEmpty: [ theResults at: each key title put: theRows asArray ] ].
	^ theResults
]

{ #category : 'examples' }
GtLWorkbenchContinueConversationExamples >> spotterSearchesTheConversationsByTitleIdAndFolder [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-11.1 the Spotter of the conversations a Claude folder keeps lists them all by title, the latest first as gt4llm''s session stores sort their sessions, each with its time and whether its recorded folder exists; typing searches them by title, by id and by recorded folder (''deleted'' finds those whose folder is gone); a pasted id that the last read does not list, such as one written since, is found by its file name; an id no transcript has finds nothing'>
	| aWorkbench theConversations aLater theTimes |
	aWorkbench := self workbenchWithAConversationOfADeletedFolder.
	self
		writeConversation: 'abcdef00-1111-2222-3333-444455556666'
		recordedIn: '/workbench/agents/gone-too'
		titled: 'Written since'
		into: aWorkbench agentHome / '.claude'.
	theConversations := self conversationsOf: aWorkbench.
	theConversations read.
	theTimes := theConversations conversations collect: [ :each | each updatedAt ].
	self
		assert: theTimes
		equals: (theTimes asSortedCollection: [ :a :b | a >= b ]) asArray.
	self
		assert: ((self spotterSearchOf: theConversations for: '') at: 'Conversations by title')
		equals: (theConversations conversations
				collect: [ :each | each title , '   ' , each updatedText , ' · ' , each recordedFolderStateText ])
				asArray.
	self
		assert: (self spotterSearchOf: theConversations for: 'DEBUGGER STACK') keys asArray
		equals: #('Conversations by title').
	self
		assert: ((self spotterSearchOf: theConversations for: 'beef') at: 'Conversations by id')
				size
		equals: 1.
	self
		assert: (((self spotterSearchOf: theConversations for: 'projects/live')
				at: 'Conversations by recorded folder')
				collect: [ :each | each copyUpTo: $  ])
		equals: {(aWorkbench agentHome / 'projects' / 'live') fullName}.
	self
		assert: (((self spotterSearchOf: theConversations for: 'deleted')
				at: 'Conversations by recorded folder')
				collect: [ :each | each copyUpTo: $  ]) asSet
		equals: {'/workbench/agents/gone-too'.
				self deletedFolderPath} asSet.
	aLater := 'abcdef00-2222-2222-3333-444455556666'.
	self
		writeConversation: aLater
		recordedIn: '/workbench/agents/later'
		titled: 'Written after the read'
		into: aWorkbench agentHome / '.claude'.
	self
		assert: ((self spotterSearchOf: theConversations for: aLater)
				at: 'Conversation with this id')
		equals: {'Continue ' , aLater , '   Written after the read · '
					, (theConversations conversationWithId: aLater) updatedText
					, ' · folder deleted'}.
	self
		assert: (self
				spotterSearchOf: theConversations
				for: 'abcdef00-1111-2222-3333-444455556666') keys asArray
		equals: #('Conversations by id').
	self
		assert: (self
				spotterSearchOf: theConversations
				for: 'abcdef00-9999-2222-3333-444455556666') isEmpty.
	^ theConversations
]

{ #category : 'examples' }
GtLWorkbenchContinueConversationExamples >> startCardContinuesAConversationInTheNewSessionForm [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.11 agent-workbench/request-11.1 the workbench''s Start card has Continue in a new work session… right after New session: it opens the New session form on the draft, continuing a conversation, with the Spotter of the conversations open on it, its search focused; Escape closes only the Spotter, and acting on a conversation leaves the form open, continuing it; a read-only workbench disables it'>
	| aWorkbench aScripter aCard aButtons aForm theScripting |
	aWorkbench := self workbenchWithAConversationOfADeletedFolder.
	theScripting := GtLWorkbenchScripterExamples new.
	aScripter := theScripting
			scripterOn: (GtLStartCardElement new workbench: aWorkbench)
			model: aWorkbench.
	aCard := (aScripter element query // GtLStartCardElement) anyOne.
	aButtons := (aScripter element query // #continueConversation) anyOne parent
			children.
	self
		assert: (aButtons indexOf: (aScripter element query // #continueConversation) anyOne)
		equals: (aButtons indexOf: (aScripter element query // #newSession) anyOne) + 1.
	self
		assert: (aScripter element query // #continueConversation) anyOne label asString
		equals: 'Continue in a new work session…'.
	self
		assert: (aScripter element query // #continueConversation) anyOne isEnabled.
	theScripting click: #continueConversation in: aScripter.
	aForm := theScripting dropdownFormIn: aScripter.
	self assert: aForm request == aWorkbench newSessionDraft.
	self assert: aForm request isContinuingAConversation.
	self
		assert: aForm conversationField conversationText
		equals: 'Choose the conversation to continue: search it, or paste its id'.
	self
		assert: (theScripting
				pulse: aScripter
				until: [ (theScripting spotterRowsIn: aScripter) size = 2 ]).
	GtLWorkbenchRequestFormExamples new
		pressKey: BlKeyboardKey escape
		in: aScripter.
	self
		assert: (theScripting
				pulse: aScripter
				until: [ (theScripting spotterIn: aScripter) isNil ]).
	self assert: (theScripting dropdownFormIn: aScripter) == aForm.
	theScripting clickInSpace: #continueConversationSearch in: aScripter.
	self
		assert: (theScripting
				search: 'live'
				inSpotterOf: aScripter
				until: [ :theRows | 
					theRows notEmpty
						and: [ theRows allSatisfy: [ :each | each includesSubstring: 'Live folder work' ] ] ]).
	GtLWorkbenchRequestFormExamples new pressEnterIn: aScripter.
	self
		assert: (theScripting
				pulse: aScripter
				until: [ (theScripting spotterIn: aScripter) isNil ]).
	self assert: (theScripting dropdownFormIn: aScripter) == aForm.
	self
		assert: aForm request conversationToContinue title
		equals: 'Live folder work'.
	self
		assert: (aForm conversationField conversationText
				beginsWith: 'Continues Live folder work').
	theScripting assertNoRenderingErrorsIn: aScripter.
	aCard workbench: (self readOnlyWorkbenchImageOn: aWorkbench).
	self
		assert: (aScripter element query // #continueConversation) anyOne isEnabled not.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchContinueConversationExamples >> titleFollowsTheChosenConversation [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.11 the title of the new work session follows the chosen conversation until the user types one: another choice, Clear and New conversation change it too; a typed title stays'>
	| aWorkbench aRequest theConversations |
	aWorkbench := self workbenchWithAConversationOfADeletedFolder.
	aRequest := self requestIn: aWorkbench.
	theConversations := aRequest continuableConversations.
	aRequest
		continueConversation: (theConversations conversationWithId: self conversationId).
	self assert: aRequest title equals: 'Debugger stack filter'.
	aRequest
		continueConversation: (theConversations conversationWithId: self liveConversationId).
	self assert: aRequest title equals: 'Live folder work'.
	aRequest forgetConversationToContinue.
	self assert: aRequest title equals: ''.
	aRequest continueConversationWithId: self conversationId.
	self assert: aRequest title equals: 'Debugger stack filter'.
	aRequest startANewConversation.
	self assert: aRequest title equals: ''.
	aRequest title: 'My own title'.
	aRequest
		continueConversation: (theConversations conversationWithId: self conversationId).
	self assert: aRequest title equals: 'My own title'.
	^ aRequest
]

{ #category : 'fixtures' }
GtLWorkbenchContinueConversationExamples >> transcriptLinesFor: anId in: aFolderPath titled: aTitle [
	"Claude Code's records, each user record with the session id and the folder it ran in."

	^ GtLClaudeTranscriptRecords new oneTurnWithASubAgentAndATitle
		collect: [ :each | 
			(each
				copyReplaceAll: '{"type":"user",'
				with: '{"type":"user","sessionId":"' , anId , '","cwd":"' , aFolderPath , '",')
				copyReplaceAll: 'Debugger stack filter'
				with: aTitle ]
]

{ #category : 'examples - ui' }
GtLWorkbenchContinueConversationExamples >> workbenchActionContinuesAConversationInTheNewSessionForm [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.11 agent-workbench/request-11.1 the workbench''s Actions menu has Continue in a new work session…, after New session: it says which Claude folder it searches and opens the New session form on the draft, continuing a conversation, which asks to choose it; a read-only workbench disables it'>
	| aWorkbench theActions anAction aDropdown aForm |
	aWorkbench := self workbenchWithAConversationOfADeletedFolder.
	theActions := GtLWorkbenchActionsExamples new
			menuOf: aWorkbench
			from: GtLWorkbenchActionTarget.
	self
		assert: ((theActions collect: [ :each | each id ]) first: 2)
		equals: #(#'workbench-new-session' #'workbench-continue-conversation').
	anAction := theActions
			detect: [ :each | each id = #'workbench-continue-conversation' ].
	self assert: (GtLWorkbenchActionsExamples new isDisabled: anAction) not.
	self
		assert: (GtLWorkbenchActionsExamples new previewOf: anAction)
		equals: 'the conversations of the Claude folder /home/.claude'.
	self assert: aWorkbench newSessionDraft isContinuingAConversation not.
	aDropdown := (anAction
			newContentForDropdown: BlElement new
			targetElement: BlElement new) stencil asElement.
	aForm := (aDropdown query // GtLWorkSessionRequestElement) anyOne.
	self assert: aForm request == aWorkbench newSessionDraft.
	self assert: aForm request isContinuingAConversation.
	self
		assert: aForm conversationField conversationText
		equals: 'Choose the conversation to continue: search it, or paste its id'.
	self assert: aForm conversationField isClearConversationShown.
	self
		assert: (GtLWorkbenchActionsExamples new
				isDisabled: ((GtLWorkbenchActionsExamples new
						menuOf: (self readOnlyWorkbenchImageOn: aWorkbench)
						from: GtLWorkbenchActionTarget)
						detect: [ :each | each id = #'workbench-continue-conversation' ])).
	^ aForm
]

{ #category : 'examples' }
GtLWorkbenchContinueConversationExamples >> workbenchAgentLaunchContinuesAConversation [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.11 the workbench agent''s launch tool takes continueConversation, the id of a conversation the agent keeps: the new work session continues it'>
	| aWorkbench aWorkSession |
	aWorkbench := self workbenchWithAConversationOfADeletedFolder.
	GtLWorkbenchMcpToolsExamples new
		call: (GtLLaunchWorkSessionTool new workbench: aWorkbench)
		with: {'prompt' -> 'What word did you reply before?'.
				'continueConversation' -> self conversationId} asDictionary.
	aWorkSession := aWorkbench workSessions first.
	self
		assert: aWorkSession agent currentConversation conversationId
		equals: self conversationId.
	self assert: aWorkSession agent currentConversation origin isBroughtIn.
	self
		assert: ((aWorkSession
				fileNamed: 'launch-' , aWorkSession agent currentRun launchId , '.sh')
				contents includesSubstring: '--resume ''' , self conversationId , '''').
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchContinueConversationExamples >> workbenchWithAConversationOfADeletedFolder [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.11 the fixture: the Claude folder of the agent home keeps a conversation whose recorded folder (an agent folder of a deleted workbench) is gone, with its subagents folder, and one of a folder that exists'>
	| aWorkbench aFile |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aFile := self addConversationsTo: aWorkbench.
	self assert: aFile exists.
	self
		assert: aFile fullName
		equals: '/home/.claude/projects/-workbench-agents-fix-the-debugger/'
				, self conversationId , '.jsonl'.
	self assert: (aWorkbench layout fileAt: self deletedFolderPath) exists not.
	^ aWorkbench
]

{ #category : 'fixtures' }
GtLWorkbenchContinueConversationExamples >> writeConversation: anId recordedIn: aFolderPath titled: aTitle into: aClaudeFolder [
	| aFile |
	aFile := aClaudeFolder / 'projects'
			/ (GtLClaudeFolder slugOf: aClaudeFolder fileSystem / aFolderPath)
			/ (anId , '.jsonl').
	aFile parent ensureCreateDirectory.
	aFile
		writeStreamDo: [ :aStream | 
			(self
				transcriptLinesFor: anId
				in: aFolderPath
				titled: aTitle)
				do: [ :each | 
					aStream
						nextPutAll: each;
						lf ] ].
	^ aFile
]

{ #category : 'fixtures' }
GtLWorkbenchContinueConversationExamples >> writeLaterCopyOf: aTranscript named: aProjectName [
	"A copy one record longer in another project, written after aTranscript, as a work session that continued it leaves."

	| aCopy |
	aCopy := aTranscript parent parent / aProjectName / aTranscript basename.
	aCopy parent ensureCreateDirectory.
	aCopy
		writeStreamDo: [ :aStream | 
			aStream
				nextPutAll: aTranscript contents;
				nextPutAll: '{"type":"last-prompt"}';
				lf ].
	^ aCopy
]
