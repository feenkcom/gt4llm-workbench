"
I show how a work session chooses where its agent runs at each start and keeps it: the change, its refusals, what the spec keeps, the set-aside of other transcript copies, Codex hooks, the preferred run mode, the header and the MCP tool sendPrompt, on the fakes of {{gtClass:GtLWorkbenchAcpExamples}}.
"
Class {
	#name : 'GtLWorkbenchRunModeExamples',
	#superclass : 'Object',
	#instVars : [
		'acpExamples'
	],
	#category : 'Gt4Llm-Workbench-Examples-Agent',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Agent'
}

{ #category : 'examples - change' }
GtLWorkbenchRunModeExamples >> aChangeIsRefusedWhileAnAgentRunIsAlive [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.20 a change of run mode is refused, with the reason, while an agent run is alive: the run stays alive and is judged by the run mode it started in'>
	| aWorkSession anOperation anItem |
	aWorkSession := self stoppedTerminalWorkSession.
	self assert: (aWorkSession sendPrompt: 'Work on') isDone.
	self assert: aWorkSession status isAgentRunAlive.
	anOperation := aWorkSession changeRunModeTo: #acp.
	self assert: anOperation isRefused.
	self assert: (anOperation summary includesSubstring: 'an agent run is alive').
	self assert: aWorkSession runMode formChoice equals: #terminal.
	self assert: aWorkSession status isAgentRunAlive.
	anItem := (aWorkSession otherRunModeMenuItemsOf: #newConversation) first.
	self assert: anItem isAllowed not.
	self assert: anItem shortRefusalReason equals: 'stop the agent first'.
	^ anOperation
]

{ #category : 'examples - change' }
GtLWorkbenchRunModeExamples >> aChangeIsRefusedWhileTheLivenessOfTheRunIsUnknown [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.20 a change of run mode is refused while the liveness of the agent run is unknown, with the reason in words'>
	| aWorkSession theProbe aStatus aReason |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	theProbe := aWorkSession latestProbe copy.
	theProbe agentLiveness: GtLAgentLiveness unknown.
	aStatus := GtLWorkSessionStatus
			probe: theProbe
			busy: nil
			capabilities: aWorkSession capabilities
			registry: aWorkSession workbench registry.
	self assert: aStatus agentState equals: #unknown.
	aReason := aStatus refusalReasonFor: #changeRunMode.
	self assert: (aReason includesSubstring: 'not known').
	self assert: aStatus noAgentRunRefusal equals: aReason.
	^ aStatus
]

{ #category : 'examples - change' }
GtLWorkbenchRunModeExamples >> aChangeOfRunModeLeavesTheRestOfTheSpec [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.19 a change of run mode changes only the run mode: the agent kind, its Claude folder and settings type, the agent folder and the image source stay as they were'>
	| aWorkSession aBefore anAfter anOperation |
	aWorkSession := self stoppedTerminalWorkSession.
	aBefore := aWorkSession spec asDictionary.
	anOperation := aWorkSession changeRunModeTo: #acp.
	self assert: anOperation isDone description: [ anOperation summary ].
	anAfter := aWorkSession spec asDictionary.
	self assert: (anAfter at: 'image') equals: (aBefore at: 'image').
	#('kind' 'terminalApplication' 'configurationParts' 'environment' 'folderPolicy' 'folder')
		do: [ :each | 
			self
				assert: ((anAfter at: 'agent') at: each ifAbsent: [ nil ])
				equals: ((aBefore at: 'agent') at: each ifAbsent: [ nil ]) ].
	self assert: (((anAfter at: 'agent') at: 'runMode') at: 'type') equals: 'acp'.
	self
		assert: ((anAfter at: 'agent') at: 'keptRunModes')
		equals: {(aBefore at: 'agent') at: 'runMode'}.
	^ aWorkSession
]

{ #category : 'examples - change' }
GtLWorkbenchRunModeExamples >> aChangeToAcpKeepsTheCopiesARequestKept [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.19 a change to ACP sets aside no copy of a conversation whose request kept the original transcripts: the plan has no such step and the copies stay'>
	| anExamples aWorkbench aRequest aWorkSession aConversation theOthers anOperation |
	anExamples := GtLWorkbenchContinueConversationExamples new.
	aWorkbench := anExamples workbenchWithAConversationOfADeletedFolder.
	aRequest := anExamples requestContinuingIn: aWorkbench.
	aRequest keepsOriginalTranscript: true.
	aWorkSession := (aWorkbench create: aRequest) workSession.
	aConversation := aWorkSession agent currentConversation.
	theOthers := aWorkSession spec agentKind
			otherTranscriptsOf: aConversation
			in: aWorkSession.
	self assert: theOthers notEmpty.
	aWorkSession stopAgent.
	anOperation := aWorkSession changeRunModeTo: #acp.
	self assert: anOperation isDone description: [ anOperation summary ].
	self
		assert: (anOperation steps collect: [ :each | each label ]) asArray
		equals: {GtLCheckRunModeAction new label.
				GtLChangeRunModeAction new label}.
	self
		assert: (aWorkSession spec agentKind otherTranscriptsOf: aConversation in: aWorkSession)
				size
		equals: theOthers size.
	^ anOperation
]

{ #category : 'examples - change' }
GtLWorkbenchRunModeExamples >> aChangeToAcpSetsAsideTheOtherCopiesOfAContinuedConversation [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.19 a change to ACP of a work session that continues a Claude conversation brought in from another project sets the other copies aside, as Create does through ACP, and records them in its origin'>
	| aWorkSession anOperation aConversation theOthers |
	aWorkSession := GtLWorkbenchContinueConversationExamples new
			continuingAConversationCopiesItsTranscriptIntoTheNewAgentFolder.
	aConversation := aWorkSession agent currentConversation.
	theOthers := aWorkSession spec agentKind
			otherTranscriptsOf: aConversation
			in: aWorkSession.
	self assert: theOthers notEmpty.
	aWorkSession stopAgent.
	anOperation := aWorkSession changeRunModeTo: #acp.
	self assert: anOperation isDone description: [ anOperation summary ].
	self
		assert: (anOperation steps collect: [ :each | each label ]) asArray
		equals: {GtLCheckRunModeAction new label.
				GtLChangeRunModeAction new label.
				GtLSetAsideOtherTranscriptsAction new label}.
	self
		assert: (aWorkSession spec agentKind otherTranscriptsOf: aConversation in: aWorkSession)
				isEmpty.
	self assert: aConversation origin setAside size equals: theOthers size.
	^ anOperation
]

{ #category : 'examples - change' }
GtLWorkbenchRunModeExamples >> aFailedStartInAnotherRunModeKeepsTheNewRunMode [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.19 the change of run mode is a step whose undo writes the former run mode back; a start in another run mode that fails after its commit point keeps the new run mode, as Start with a GT window keeps its window, and the Runs in row changes it back'>
	| aWorkSession anOperation aChange anUndo |
	aWorkSession := self stoppedTerminalWorkSession.
	(self acpExamples acpImageOf: aWorkSession workbench)
		failWith: 'the adapter did not start'.
	anOperation := aWorkSession sendPrompt: 'Through ACP' runningIn: #acp.
	self assert: anOperation isDone not.
	self assert: aWorkSession runMode formChoice equals: #acp.
	aChange := (anOperation steps
			detect: [ :each | each label = GtLChangeRunModeAction new label ]) planStep
			action.
	anUndo := aChange undoActionIn: nil.
	self assert: (anUndo at: #to) equals: (aChange at: #from).
	self assert: ((anUndo at: #to) at: 'type') equals: 'terminal'.
	aWorkSession stopImage.
	self assert: (aWorkSession changeRunModeTo: #terminal) isDone.
	self assert: aWorkSession runMode formChoice equals: #terminal.
	self assert: (aWorkSession spec agent runModeOfType: 'acp') notNil.
	^ anUndo
]

{ #category : 'examples - change' }
GtLWorkbenchRunModeExamples >> aHooksFileOfTheUserNeverMakesACodexLaunchRenderAgain [
	"A .codex/hooks.json that the workbench does not own is the user's: while the settings ask for no hooks, it stays, and a launch does not render the configuration again for it."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.19 a Codex launch renders the configuration again only for the workbench''s own hooks file: a hooks file of the user stays and makes no launch render again'>
	| aCodexExamples aWorkSession aHooks anOperation |
	aCodexExamples := GtLWorkbenchCodexExamples new.
	aWorkSession := aCodexExamples
			answeringRefreshes: (aCodexExamples
					codexWorkSessionWithSettings: [ :theSettings | theSettings at: #codexWritesHooks put: false ]).
	aHooks := aWorkSession agentFolder directory / '.codex' / 'hooks.json'.
	aHooks parent ensureCreateDirectory.
	aHooks writeStreamDo: [ :aStream | aStream nextPutAll: '{"hooks":{}}' ].
	self
		assert: (aWorkSession spec agentKind
				configurationIsStaleFor: aWorkSession runMode
				in: aWorkSession) not.
	self assert: aWorkSession stopAgent isDone.
	anOperation := aWorkSession
			launch: (GtLAgentLaunch newConversationWith: 'In Terminal').
	self assert: anOperation isDone description: [ anOperation summary ].
	self
		assert: (anOperation steps
				noneSatisfy: [ :each | each label = GtLRenderAgentConfigurationAction new label ]).
	self assert: aHooks contents equals: '{"hooks":{}}'.
	^ aWorkSession
]

{ #category : 'examples - change' }
GtLWorkbenchRunModeExamples >> aNewConversationThroughAcpSetsAsideNothingAndAFailedContinueRenamesBack [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.19 only a start that continues the conversation sets its other copies aside: a new conversation through ACP plans no such step; a continue through ACP that fails before its commit point renames them back, and the origin forgets them'>
	| aWorkSession aConversation theOthers anOperation |
	aWorkSession := GtLWorkbenchContinueConversationExamples new
			continuingAConversationCopiesItsTranscriptIntoTheNewAgentFolder.
	aConversation := aWorkSession agent currentConversation.
	theOthers := aWorkSession spec agentKind
			otherTranscriptsOf: aConversation
			in: aWorkSession.
	self assert: theOthers notEmpty.
	aWorkSession stopAgent.
	anOperation := aWorkSession
			launch: ((GtLAgentLaunch newConversationWith: 'A new one') runningIn: #acp).
	self assert: anOperation label equals: 'New conversation through ACP'.
	self
		assert: (anOperation steps
				noneSatisfy: [ :each | each label = GtLSetAsideOtherTranscriptsAction new label ]).
	self assert: aWorkSession runMode formChoice equals: #terminal.
	anOperation := aWorkSession
			launch: ((GtLAgentLaunch continueConversationWith: 'Go on') runningIn: #acp).
	self assert: anOperation label equals: 'Continue the conversation through ACP'.
	self
		assert: (anOperation steps
				anySatisfy: [ :each | each label = GtLSetAsideOtherTranscriptsAction new label ]).
	self assert: anOperation isDone not.
	self assert: aWorkSession runMode formChoice equals: #terminal.
	self
		assert: (aWorkSession spec agentKind otherTranscriptsOf: aConversation in: aWorkSession)
				size
		equals: theOthers size.
	self assert: aConversation origin setAside isEmpty.
	^ anOperation
]

{ #category : 'examples - change' }
GtLWorkbenchRunModeExamples >> aPlainStartUsesTheRunModeOfTheLastStart [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.19 the run mode of a work session is the one it was last started in or set to: the next plain Start and continue uses it'>
	| aWorkSession anOperation |
	aWorkSession := self stoppedTerminalWorkSession.
	self
		assert: (aWorkSession sendPrompt: 'Once through ACP' runningIn: #acp) isDone.
	self assert: aWorkSession stopAgent isDone.
	self assert: aWorkSession stopImage isDone.
	anOperation := aWorkSession sendPrompt: 'Again'.
	self assert: anOperation isDone description: [ anOperation summary ].
	self
		assert: (anOperation steps
				noneSatisfy: [ :each | each label = GtLChangeRunModeAction new label ]).
	self assert: aWorkSession agent currentRun runModeName equals: 'acp'.
	^ aWorkSession
]

{ #category : 'examples - spec' }
GtLWorkbenchRunModeExamples >> aSpecKeepsTheRecordsOfTheRunModesItUsed [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.19 the spec keeps one current run mode and the records of the other run modes the work session used, each with its parameters (the ACP adapter pin), and reads them back'>
	| anAgentSpec anAcp aRead |
	anAgentSpec := GtLAgentSpec new.
	anAgentSpec runMode: GtLTerminalRunMode new.
	anAcp := GtLRecordTypes new
			recordFrom: {'type' -> 'acp'.
					'adapterPackage' -> GtLAcpAdapter claudeAgentAcp packageName.
					'adapterVersion' -> GtLAcpAdapter claudeAgentAcp version} asDictionary
			role: #runMode.
	anAgentSpec useRunMode: anAcp.
	self assert: anAgentSpec runMode == anAcp.
	self
		assert: (anAgentSpec keptRunModes collect: [ :each | each jsonType ]) asArray
		equals: #('terminal').
	anAgentSpec useRunMode: GtLTerminalRunMode new.
	self
		assert: ((anAgentSpec runModeOfType: 'acp') asSpecDictionary at: 'adapterVersion')
		equals: GtLAcpAdapter claudeAgentAcp version.
	aRead := GtLAgentSpec
			readFrom: (STONJSON fromString: (STONJSON toString: anAgentSpec asDictionary))
			types: GtLRecordTypes new.
	self assert: aRead runMode jsonType equals: 'terminal'.
	self
		assert: (aRead runModeOfType: 'acp') asSpecDictionary
		equals: (anAgentSpec runModeOfType: 'acp') asSpecDictionary.
	self assert: (GtLAgentSpec new asDictionary includesKey: 'keptRunModes') not.
	^ aRead
]

{ #category : 'examples - change' }
GtLWorkbenchRunModeExamples >> aStartInTerminalIsRefusedOnAHostWithoutATerminal [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.19 a change to Terminal of a work session that names no terminal application is refused when its host has no terminal to open; a refused item says so in a few words, and the Runs in row marks Terminal refused, with the reason as its comment'>
	| aWorkSession aReason anOption |
	aWorkSession := self stoppedTerminalWorkSession.
	self assert: (aWorkSession changeRunModeTo: #acp) isDone.
	aWorkSession system host: (GtLHost named: 'Plan9' architecture: 'x86_64').
	aReason := aWorkSession refusalToRunIn: #terminal.
	self assert: (aReason includesSubstring: 'not built for Plan9').
	self
		assert: (aWorkSession shortRefusalToRunIn: #terminal)
		equals: 'not in Terminal: no terminal'.
	anOption := (GtLNextRunProperties workSession: aWorkSession) runsInOption.
	self
		assert: ((anOption at: 'options') collect: [ :each | each at: 'name' ]) asArray
		equals: #('ACP' 'Terminal (refused)').
	self
		assert: (anOption at: 'description')
		equals: 'Terminal is refused: ' , aReason.
	self assert: (aWorkSession changeRunModeTo: #terminal) isDone not.
	self assert: aWorkSession runMode formChoice equals: #acp.
	^ aReason
]

{ #category : 'examples - change' }
GtLWorkbenchRunModeExamples >> aStartInTerminalIsRefusedUnderAWaitingAcpRun [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.19 while an ACP run waits for a prompt, a start in Terminal is refused with the reason through the model, the Chat composer and MCP sendPrompt, which names runMode as the cause; the ACP run stays alive and the work session stays in ACP'>
	| aWorkSession aRun anOperation aComposer aLaunch aCall |
	aWorkSession := self acpExamples acpWorkSessionStartedWithoutAPrompt.
	aRun := aWorkSession agent currentRun.
	self assert: aWorkSession runMode formChoice equals: #acp.
	anOperation := aWorkSession sendPrompt: 'In the terminal' runningIn: #terminal.
	self assert: anOperation isRefused.
	self
		assert: (anOperation summary asString
				includesSubstring: 'where the agent runs cannot change now: an agent run is alive').
	aComposer := GtLAgentComposerElement new workSession: aWorkSession.
	aLaunch := aComposer runModeChoices detect: [ :each | each isContinuation ].
	self
		assert: (aLaunch labelIn: aWorkSession)
		equals: 'Continue the conversation in Terminal'.
	self assert: (aLaunch runModeRefusalIn: aWorkSession) notNil.
	aComposer editor text: 'In the terminal'.
	self assert: (aComposer launch: aLaunch) isRefused.
	self assert: aComposer prompt equals: 'In the terminal'.
	aCall := GtLWorkbenchMcpToolsExamples new
			call: (GtLSendPromptTool new workbench: aWorkSession workbench)
			with: {'workSessionId' -> aWorkSession id.
					'prompt' -> 'In the terminal'.
					'runMode' -> 'terminal'} asDictionary.
	self assert: aCall result isGtLlmErrorResult.
	self
		assert: (aCall result targetObject errorMessage
				includesSubstring: 'sendPrompt refused: the agent cannot start in Terminal while a run may be alive (an agent run is alive: stop the agent first): stop it with stopAgent, wait with waitUntilWorkSession until its agentState is ended, then send again').
	self assert: aWorkSession agent currentRun == aRun.
	self assert: aWorkSession agent isRunAlive.
	self assert: aWorkSession runMode formChoice equals: #acp.
	^ aCall
]

{ #category : 'examples - change' }
GtLWorkbenchRunModeExamples >> aStartThroughAcpIsRefusedForAnMcpServerAcpCannotCarry [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.19 an MCP server that the ACP request cannot carry refuses a start through ACP when it is planned: the change, the start items of the other run mode (with a short reason) and Start and continue through ACP, which starts nothing'>
	| aWorkSession aReason anItem anOperation |
	aWorkSession := self terminalWorkSessionWithAnMcpServerAcpCannotCarry.
	aReason := aWorkSession refusalToRunIn: #acp.
	self assert: (aReason includesSubstring: 'the ACP request cannot carry it').
	anOperation := aWorkSession changeRunModeTo: #acp.
	self assert: anOperation isRefused.
	anItem := (aWorkSession otherRunModeMenuItemsOf: #startAndContinue) first.
	self assert: anItem isAllowed not.
	self assert: anItem refusalReason equals: aReason.
	self
		assert: anItem shortRefusalReason
		equals: 'not through ACP: MCP server entra'.
	anOperation := aWorkSession sendPrompt: 'Through ACP' runningIn: #acp.
	self assert: anOperation isRefused.
	self assert: (anOperation summary asString includesSubstring: 'cannot carry').
	self assert: aWorkSession status isImageAlive not.
	self assert: aWorkSession runMode formChoice equals: #terminal.
	^ anOperation
]

{ #category : 'examples - change' }
GtLWorkbenchRunModeExamples >> aTerminalWorkSessionContinuesItsConversationThroughAcpAndBack [
	<gtExample>
	<return: #GtLWorkSession>
	<gtLRequirement: 'agent-workbench/request-9.19 a start in another run mode changes the run mode first and continues the same conversation: Terminal, then through ACP (the request resumes the id), then in Terminal again (claude --resume with the id); the ACP adapter pin is kept'>
	| aWorkSession anId anOperation aRun aRequest aWrapper |
	aWorkSession := self stoppedTerminalWorkSession.
	anId := aWorkSession agent currentConversation conversationId.
	anOperation := aWorkSession sendPrompt: 'Go on through ACP' runningIn: #acp.
	self assert: anOperation isDone description: [ anOperation summary ].
	self assert: aWorkSession runMode formChoice equals: #acp.
	aRun := aWorkSession agent currentRun.
	aRequest := STONJSON
			fromString: (aWorkSession fileNamed: 'acp-' , aRun launchId , '.json') contents.
	self assert: (aRequest at: 'resume') equals: anId.
	self assert: aWorkSession stopAgent isDone.
	self assert: aWorkSession stopImage isDone.
	anOperation := aWorkSession
			sendPrompt: 'Back in the terminal'
			runningIn: #terminal.
	self assert: anOperation isDone description: [ anOperation summary ].
	aWrapper := (aWorkSession runMode
			wrapperFileOf: aWorkSession agent currentRun
			in: aWorkSession) contents.
	self assert: (aWrapper includesSubstring: '--resume').
	self assert: (aWrapper includesSubstring: anId).
	self assert: aWorkSession agent conversations size equals: 1.
	self
		assert: (aWorkSession agent currentConversation runs
				collect: [ :each | each runModeName ]) asArray
		equals: #('terminal' 'acp' 'terminal').
	self
		assert: ((aWorkSession spec agent runModeOfType: 'acp') asSpecDictionary
				at: 'adapterVersion')
		equals: GtLAcpAdapter claudeAgentAcp version.
	^ aWorkSession
]

{ #category : 'fixtures' }
GtLWorkbenchRunModeExamples >> acpExamples [
	^ acpExamples ifNil: [ acpExamples := GtLWorkbenchAcpExamples new ]
]

{ #category : 'examples - change' }
GtLWorkbenchRunModeExamples >> anEditedHooksFileOfTheWorkbenchStaysThroughAcp [
	"The workbench's own .codex/hooks.json, once the user edited it, is the user's too: a launch through ACP, which wants no hooks, does not render the configuration again for it; unedited, the same file is stale there."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.19 a Codex launch renders the configuration again only for the workbench''s own hooks file: a hooks file of the user stays and makes no launch render again'>
	| aCodexExamples aWorkSession aHooks aKind anAcp |
	aCodexExamples := GtLWorkbenchCodexExamples new.
	aWorkSession := aCodexExamples
			answeringRefreshes: (aCodexExamples
					codexWorkSessionWithSettings: [ :theSettings | theSettings at: #codexWritesHooks put: true ]).
	aHooks := aWorkSession agentFolder directory / '.codex' / 'hooks.json'.
	self assert: aHooks exists.
	aKind := aWorkSession spec agentKind.
	anAcp := GtLAcpRunMode new.
	self assert: (aKind configurationIsStaleFor: anAcp in: aWorkSession).
	aHooks
		writeStreamDo: [ :aStream | 
			aStream
				setToEnd;
				nextPutAll: ' ' ].
	self assert: (aKind configurationIsStaleFor: anAcp in: aWorkSession) not.
	self
		assert: (aKind configurationIsStaleFor: aWorkSession runMode in: aWorkSession) not.
	^ aWorkSession
]

{ #category : 'examples - change' }
GtLWorkbenchRunModeExamples >> codexHooksFollowAChangeOfRunMode [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.19 a Codex launch writes or removes the workbench''s .codex/hooks.json for the run mode it runs in, not the change of run mode: after a start through ACP that failed, the next start in Terminal has its hooks'>
	| aCodexExamples aWorkSession aHooks anOperation |
	aCodexExamples := GtLWorkbenchCodexExamples new.
	aWorkSession := aCodexExamples
			answeringRefreshes: (aCodexExamples
					codexWorkSessionWithSettings: [ :theSettings | theSettings at: #codexWritesHooks put: true ]).
	aHooks := aWorkSession agentFolder directory / '.codex' / 'hooks.json'.
	self assert: aHooks exists.
	self assert: aWorkSession stopAgent isDone.
	anOperation := aWorkSession
			launch: ((GtLAgentLaunch newConversationWith: 'Through ACP') runningIn: #acp).
	self assert: anOperation isDone not.
	self
		assert: ((anOperation steps collect: [ :each | each label ]) first: 3) asArray
		equals: {GtLCheckRunModeAction new label.
				GtLChangeRunModeAction new label.
				GtLRenderAgentConfigurationAction new label}.
	self assert: aWorkSession runMode formChoice equals: #terminal.
	self assert: aHooks exists not.
	anOperation := aWorkSession
			launch: (GtLAgentLaunch newConversationWith: 'In Terminal').
	self assert: anOperation isDone description: [ anOperation summary ].
	self
		assert: (anOperation steps
				anySatisfy: [ :each | each label = GtLRenderAgentConfigurationAction new label ]).
	self assert: aHooks exists.
	self assert: aWorkSession stopAgent isDone.
	anOperation := aWorkSession changeRunModeTo: #acp.
	self
		assert: (anOperation steps collect: [ :each | each label ]) asArray
		equals: {GtLCheckRunModeAction new label.
				GtLChangeRunModeAction new label}.
	^ aWorkSession
]

{ #category : 'examples - ui' }
GtLWorkbenchRunModeExamples >> everyStartOfTheComposerLiesInsideItAtTheDefaultToolWidth [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.19 the Chat composer shows the starts in the work session''s run mode as buttons beside Send and the starts in the other run mode in one dropdown after them: at the default tool width every button it shows lies inside it, with one MCP service and with two'>
	^ {self stoppedAgentInARunningImage.
		GtLWorkbenchExamples new startedSecondMcpServer}
		collect: [ :aWorkSession | 
			| aScripter aComposer theShown |
			aWorkSession stopAgent.
			aScripter := GtLWorkbenchScripterExamples new toolOn: aWorkSession.
			aComposer := (aScripter element query // GtLAgentComposerElement) anyOne.
			self assert: aComposer runModeChoiceIds notEmpty.
			self
				assert: (aComposer runModeChoiceIds allSatisfy: [ :each | each endsWith: '-acp' ]).
			self
				assert: (aComposer otherChoiceIds noneSatisfy: [ :each | each endsWith: '-acp' ]).
			self assert: aComposer runModesButton isAttachedToSceneGraph.
			theShown := (aComposer query // BrButton) all
					select: [ :each | each isVisible ].
			self assert: theShown size equals: aComposer otherChoiceIds size + 2.
			theShown
				do: [ :each | 
					self
						assert: (aComposer boundsInSpace containsRect: each boundsInSpace)
						description: [ each label asString , ' lies outside the composer' ] ].
			aScripter ]
]

{ #category : 'examples - change' }
GtLWorkbenchRunModeExamples >> resumeInATerminalChangesAnAcpWorkSessionToTerminal [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.19 Resume in a terminal of a work session that runs its agent through ACP picks the item that first changes it to Terminal'>
	| aWorkSession anItem |
	aWorkSession := self stoppedTerminalWorkSession.
	self assert: (aWorkSession changeRunModeTo: #acp) isDone.
	anItem := (GtLResumeCommand workSession: aWorkSession) chooseAction.
	self assert: anItem runModeChoice equals: #terminal.
	self assert: anItem label equals: 'Start and continue in Terminal'.
	self
		assert: (anItem description beginsWith: 'First changes where the agent runs to Terminal').
	self assert: (aWorkSession changeRunModeTo: #terminal) isDone.
	self
		assert: (GtLResumeCommand workSession: aWorkSession) chooseAction runModeChoice isNil.
	^ anItem
]

{ #category : 'examples - mcp' }
GtLWorkbenchRunModeExamples >> sendPromptToolSaysWhatToDoWhenARunModeIsRefused [
	"A runMode that the agent cannot run in names the cause once, and the prompt without runMode goes to the agent where it runs; a work session without an agent says only that."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-13.1 sendPrompt with a runMode the agent cannot run in says why and that the prompt without runMode goes to the agent where it runs; on a work session without an agent it says only that it has no agent'>
	| aWorkSession aTool aCall anImageOnly |
	aWorkSession := self terminalWorkSessionWithAnMcpServerAcpCannotCarry.
	aTool := GtLSendPromptTool new workbench: aWorkSession workbench.
	aCall := GtLWorkbenchMcpToolsExamples new
			call: aTool
			with: {'workSessionId' -> aWorkSession id.
					'prompt' -> 'Go on'.
					'runMode' -> 'acp'} asDictionary.
	self assert: aCall result isGtLlmErrorResult.
	self
		assert: (aCall result targetObject errorMessage
				beginsWith: 'sendPrompt refused: the agent cannot run through ACP: the headers helper of the MCP server entra').
	self
		assert: (aCall result targetObject errorMessage
				endsWith: '; without runMode the prompt goes to the agent in Terminal').
	self assert: aWorkSession runMode formChoice equals: #terminal.
	anImageOnly := GtLWorkbenchActionsExamples new stoppedImageOnlyWorkSession.
	aCall := GtLWorkbenchMcpToolsExamples new
			call: (GtLSendPromptTool new workbench: anImageOnly workbench)
			with: {'workSessionId' -> anImageOnly id.
					'prompt' -> 'Go on'.
					'runMode' -> 'acp'} asDictionary.
	self
		assert: aCall result targetObject errorMessage
		equals: 'sendPrompt refused: this work session has no agent'.
	^ aCall
]

{ #category : 'examples - mcp' }
GtLWorkbenchRunModeExamples >> sendPromptToolStartsInItsRunModeOnARunningImage [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-13.1 sendPrompt runMode also names the run mode of a continue and of a new conversation (newConversation) in a running image, which the work session keeps'>
	| aWorkSession aTool |
	aWorkSession := self stoppedAgentInARunningImage.
	aTool := GtLSendPromptTool new workbench: aWorkSession workbench.
	GtLWorkbenchMcpToolsExamples new
		call: aTool
		with: {'workSessionId' -> aWorkSession id.
				'prompt' -> 'Go on'.
				'runMode' -> 'acp'} asDictionary.
	self assert: aWorkSession runMode formChoice equals: #acp.
	self
		assert: aWorkSession submissions lastOperation label
		equals: 'Continue the conversation through ACP'.
	self assert: aWorkSession stopAgent isDone.
	GtLWorkbenchMcpToolsExamples new
		call: aTool
		with: {'workSessionId' -> aWorkSession id.
				'prompt' -> 'Something else'.
				'newConversation' -> true.
				'runMode' -> 'terminal'} asDictionary.
	self assert: aWorkSession runMode formChoice equals: #terminal.
	self
		assert: aWorkSession submissions lastOperation label
		equals: 'New conversation in Terminal'.
	^ aWorkSession
]

{ #category : 'examples - mcp' }
GtLWorkbenchRunModeExamples >> sendPromptToolTakesARunMode [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-13.1 sendPrompt runMode starts the agent in that run mode and the work session keeps it; refused with the reason while an agent run is alive; listWorkSessions reports the run mode of the next start'>
	| aWorkSession aTool aCall aSummary |
	aWorkSession := self stoppedTerminalWorkSession.
	aTool := GtLSendPromptTool new workbench: aWorkSession workbench.
	aCall := GtLWorkbenchMcpToolsExamples new
			call: aTool
			with: {'workSessionId' -> aWorkSession id.
					'prompt' -> 'Go on'.
					'runMode' -> 'acp'} asDictionary.
	self assert: aWorkSession runMode formChoice equals: #acp.
	aSummary := GtLWorkSessionSummary of: aWorkSession.
	self assert: aSummary runMode equals: 'acp'.
	aCall := GtLWorkbenchMcpToolsExamples new
			call: aTool
			with: {'workSessionId' -> aWorkSession id.
					'prompt' -> 'In the terminal'.
					'runMode' -> 'terminal'} asDictionary.
	self assert: aWorkSession runMode formChoice equals: #acp.
	self assert: (aTool description includesSubstring: 'runMode').
	^ aCall
]

{ #category : 'fixtures' }
GtLWorkbenchRunModeExamples >> serverAcpCannotCarry [
	^ GtLHttpMcpServer new
		name: 'entra';
		url: 'https://tools.example.com/mcp';
		headersHelper: '.claude/helpers/entra-token.sh';
		yourself
]

{ #category : 'fixtures' }
GtLWorkbenchRunModeExamples >> stoppedAgentInARunningImage [
	"The work session of stoppedTerminalWorkSession after a first prompt: its image runs and its agent is stopped, in Terminal."

	| aWorkSession |
	aWorkSession := self stoppedTerminalWorkSession.
	self assert: (aWorkSession sendPrompt: 'Work on') isDone.
	self assert: aWorkSession stopAgent isDone.
	^ aWorkSession
]

{ #category : 'fixtures' }
GtLWorkbenchRunModeExamples >> stoppedTerminalWorkSession [
	"A Claude Code work session created in Terminal on the fakes, with an ACP agent image fake, its agent and image stopped."

	| aWorkbench aRequest anOperation aWorkSession |
	aWorkbench := self acpExamples workbenchWithNpm: #installs.
	self acpExamples acpImageOf: aWorkbench.
	aRequest := self acpExamples acpRequestIn: aWorkbench.
	aRequest useRunModeChoice: #terminal.
	anOperation := aWorkbench create: aRequest.
	self assert: anOperation isDone description: [ anOperation summary ].
	aWorkSession := anOperation workSession.
	self assert: aWorkSession stopAgent isDone.
	self assert: aWorkSession stopImage isDone.
	^ aWorkSession
]

{ #category : 'fixtures' }
GtLWorkbenchRunModeExamples >> terminalWorkSessionWithAnMcpServerAcpCannotCarry [
	"A Claude Code work session in Terminal, stopped, with an MCP server whose headers helper only the agent folder's .mcp.json or Claude Code in Terminal can use."

	| aWorkbench aRequest anOperation aWorkSession |
	aWorkbench := self acpExamples workbenchWithNpm: #installs.
	self acpExamples acpImageOf: aWorkbench.
	aRequest := self acpExamples acpRequestIn: aWorkbench.
	aRequest useRunModeChoice: #terminal.
	aRequest addMcpServerConfiguration: self serverAcpCannotCarry.
	anOperation := aWorkbench create: aRequest.
	self assert: anOperation isDone description: [ anOperation summary ].
	aWorkSession := anOperation workSession.
	self assert: aWorkSession stopAgent isDone.
	self assert: aWorkSession stopImage isDone.
	^ aWorkSession
]

{ #category : 'examples - settings' }
GtLWorkbenchRunModeExamples >> theFormSaysThatTheRunModeIsThePreferredOne [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.21 the New session form says under the run modes, in a note that wraps, when the run mode is the workbench''s Preferred run mode, and says nothing for another one'>
	| aWorkbench aRequest aForm |
	aWorkbench := self acpExamples workbenchWithNpm: #installs.
	self assert: (aWorkbench changeSettingAt: #preferredRunMode to: 'acp') isNil.
	aRequest := aWorkbench newRequest.
	aForm := GtLWorkSessionRequestElement new request: aRequest.
	self
		assert: (aForm query // #'run-mode-origin') anyOne text asString
		equals: 'the Preferred run mode (Settings)'.
	self assert: (aForm query // #'run-mode-origin') anyOne visibility isVisible.
	aRequest useRunModeChoice: #terminal.
	aForm refresh.
	self assert: (aForm query // #'run-mode-origin') anyOne text asString isEmpty.
	self
		assert: (aForm query // #'run-mode-origin') anyOne visibility isVisible not.
	^ aForm
]

{ #category : 'examples - change' }
GtLWorkbenchRunModeExamples >> theGuardFindsNoTerminalOnALinuxHostWithoutOne [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.19 on Linux the guard of a start in Terminal looks the terminal program up, as the host finds programs, and refuses when none is found'>
	| aHostExamples |
	aHostExamples := GtLWorkbenchHostExamples new.
	self
		assert: ((aHostExamples linuxTerminalWithPrograms: #()) refusalToOpen
				includesSubstring: 'no terminal program is found').
	self
		assert: (aHostExamples linuxTerminalWithPrograms: #('kitty')) refusalToOpen isNil.
	^ aHostExamples linuxTerminalWithPrograms: #()
]

{ #category : 'examples - change' }
GtLWorkbenchRunModeExamples >> theGuardRefusesARunModeRefusedSinceThePlan [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.19 the guard of a change of run mode checks again when it runs: a run mode refused since the plan was made (here an MCP server ACP cannot carry, added after the plan) fails the plan at the guard, and the run mode stays'>
	| aWorkSession anOperation aGuard |
	aWorkSession := self stoppedTerminalWorkSession.
	anOperation := aWorkSession newOperation: #changeRunMode with: #acp.
	anOperation buildSteps.
	self assert: anOperation steps size equals: 2.
	aWorkSession spec agent
		mcpServers: (aWorkSession spec agent mcpServers copyWith: self serverAcpCannotCarry).
	anOperation := aWorkSession submit: anOperation.
	self assert: anOperation isRefused not.
	self assert: anOperation isDone not.
	aGuard := anOperation steps
			detect: [ :each | each label = GtLCheckRunModeAction new label ].
	self
		assert: (aGuard message asString includesSubstring: 'the ACP request cannot carry it').
	self assert: aWorkSession runMode formChoice equals: #terminal.
	^ anOperation
]

{ #category : 'examples - change' }
GtLWorkbenchRunModeExamples >> theGuardRefusesATerminalTheHostNoLongerFinds [
	"The guard of a change to Terminal asks the host again when it runs (GtLAgentRunMode>>#hostRefusalToStartIn:): on a Linux host whose terminal programs are gone since the plan was made, no terminal program is found, the plan fails at the guard and the run mode stays ACP."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.19 the guard of a change to Terminal runs the host''s own check: on a Linux host without a terminal program it fails, and the work session keeps its run mode'>
	| aWorkSession anOperation aMacHost aGuard |
	aWorkSession := self stoppedTerminalWorkSession.
	self assert: (aWorkSession changeRunModeTo: #acp) isDone.
	anOperation := aWorkSession newOperation: #changeRunMode with: #terminal.
	anOperation buildSteps.
	aMacHost := aWorkSession system host.
	aWorkSession system
		host: (GtLExampleLinuxHost withoutTerminalsProcesses: aMacHost processes).
	[ self assert: (aWorkSession refusalToRunIn: #terminal) isNil.
	anOperation := aWorkSession submit: anOperation ]
		ensure: [ aWorkSession system host: aMacHost ].
	self assert: anOperation isRefused not.
	self assert: anOperation isDone not.
	aGuard := anOperation steps
			detect: [ :each | each label = GtLCheckRunModeAction new label ].
	self
		assert: (aGuard message asString
				includesSubstring: 'no terminal program is found on this Linux host').
	self assert: aWorkSession runMode formChoice equals: #acp.
	^ anOperation
]

{ #category : 'examples - ui' }
GtLWorkbenchRunModeExamples >> theHeaderKeepsTheTitleWholeInANarrowTool [
	"Start and continue in Terminal, its dropdown, Start image, Lifecycle and Actions leave too little room for the title in a tool about 600 pixels wide: they go to a line under it, and come back beside it in a wider tool."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.19 the header''s title stays whole at the width of a tool beside another one: the buttons and menus go to a line under it when they do not fit beside it'>
	| aScripters aWorkSession aScripter aHeader |
	aScripters := GtLWorkbenchScripterExamples new.
	aWorkSession := self stoppedTerminalWorkSession.
	aScripter := aScripters
			scripterOn: (GtLWorkSessionToolElement new workSession: aWorkSession)
			model: aWorkSession
			extent: 1300 @ 600.
	aHeader := aScripters headerIn: aScripter.
	self assert: (aHeader width between: 500 and: 700).
	self assert: aHeader isToolbarTopRight not.
	self assert: aHeader titleLabel width >= (aHeader titleWidth - 1).
	self
		assert: (aHeader query // #startAndContinue) anyOne label asString
		equals: 'Start and continue in Terminal'.
	aScripter element space extent: 1600 @ 600.
	aScripter pulseUntilReady.
	aScripter pulseUntilReady.
	self assert: aHeader isToolbarTopRight.
	self assert: aHeader titleLabel width >= (aHeader titleWidth - 1).
	aScripters assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples - ui' }
GtLWorkbenchRunModeExamples >> theHeaderOffersTheOtherRunModeAndTheRunsInRow [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.19 the header''s Start and continue says where it starts the agent and has the other run mode beside it; the next-run properties have a Runs in row that changes the run mode without starting, read only while a run is alive'>
	| aWorkSession aHeader theProperties anOption |
	aWorkSession := self stoppedTerminalWorkSession.
	aHeader := GtLWorkSessionHeaderElement new workSession: aWorkSession.
	self
		assert: (aHeader query // #startAndContinue) anyOne label asString
		equals: 'Start and continue in Terminal'.
	self
		assert: (aHeader query // #'header-run-modes-startAndContinue') all size
		equals: 1.
	theProperties := aWorkSession agentSessionProperties.
	anOption := theProperties configOptions
			detect: [ :each | (each at: 'id') = 'runsIn' ].
	self assert: (anOption at: 'currentValue') equals: 'terminal'.
	theProperties setConfigOption: 'runsIn' value: 'acp'.
	self assert: theProperties failureText isNil.
	self assert: aWorkSession runMode formChoice equals: #acp.
	self assert: aWorkSession status isImageAlive not.
	^ aHeader
]

{ #category : 'examples - change' }
GtLWorkbenchRunModeExamples >> theOnboardingNoteIsForTerminalStartsAndSwitchesOnly [
	<gtExample>
	<return: #GtLWorkSession>
	<gtLRequirement: 'agent-workbench/request-14.1 agent-workbench/request-9.19 a Claude folder whose .claude.json lacks hasCompletedOnboarding, as a run through ACP leaves it, is a note for a start in a Terminal, which stops at the first-run onboarding, and for a change to a Terminal, also in the notes of sendPrompt''s answer to the MCP client; a request through ACP, which does not stop there, gets none'>
	| aWorkbench aFolder aRequest onboardingNotes anOperation aWorkSession aCheck theTools aSummary |
	aWorkbench := self acpExamples workbenchWithNpm: #installs.
	self acpExamples acpImageOf: aWorkbench.
	aFolder := (aWorkbench agentHome / '.claude-custom') ensureCreateDirectory.
	aFolder / '.claude.json'
		writeStreamDo: [ :aStream | aStream nextPutAll: '{"firstStartTime": "2027-01-01T08:00:00Z"}' ].
	onboardingNotes := [ :aRequestToAsk | 
		(aRequestToAsk notes
			select: [ :each | each includesSubstring: 'first-run onboarding' ]) asArray ].
	aRequest := self acpExamples acpRequestIn: aWorkbench.
	aRequest claudeFolder: aFolder fullName.
	self assert: (onboardingNotes value: aRequest) equals: #().
	aRequest useRunModeChoice: #terminal.
	self assert: (onboardingNotes value: aRequest) size equals: 1.
	aRequest useRunModeChoice: #acp.
	anOperation := aWorkbench create: aRequest.
	self assert: anOperation isDone description: [ anOperation summary ].
	aWorkSession := anOperation workSession.
	self assert: aWorkSession stopAgent isDone.
	anOperation := aWorkSession changeRunModeTo: #terminal.
	self assert: anOperation isDone description: [ anOperation summary ].
	aCheck := anOperation steps
			detect: [ :each | each label = 'Check where the agent can run' ].
	self
		assert: (aCheck message
				includesSubstring: 'has not been through Claude Code''s first-run onboarding yet')
		description: [ aCheck message ].
	theTools := GtLWorkbenchMcpToolsExamples new.
	aSummary := theTools
			jsonOf: (theTools
					call: (GtLSendPromptTool new workbench: aWorkbench)
					with: {'workSessionId' -> aWorkSession id.
							'prompt' -> 'Reply with the word READY and nothing else.'.
							'runMode' -> 'terminal'} asDictionary).
	self
		assert: ((aSummary at: 'notes' ifAbsent: [ #() ])
				anySatisfy: [ :each | each includesSubstring: 'first-run onboarding' ])
		description: [ aSummary printString ].
	^ aWorkSession
]

{ #category : 'examples - change' }
GtLWorkbenchRunModeExamples >> theOverviewSaysWhereTheNextStartRunsTheAgent [
	<gtExample>
	<return: #GtLWorkSession>
	<gtLRequirement: 'agent-workbench/request-9.19 agent-workbench/request-4.10 the Overview of a work session with an agent has a row Runs in, Terminal or ACP: where its next start runs the agent, the run mode it was last started in or set to'>
	| aWorkSession runsIn |
	aWorkSession := self stoppedTerminalWorkSession.
	runsIn := [ (aWorkSession overviewRows
			detect: [ :each | each label = 'Runs in' ]
			ifNone: [ nil ]) ifNotNil: [ :aRow | aRow displayText asString ] ].
	self assert: runsIn value equals: 'Terminal'.
	self assert: (aWorkSession changeRunModeTo: #acp) isDone.
	self assert: runsIn value equals: 'ACP'.
	^ aWorkSession
]

{ #category : 'examples - settings' }
GtLWorkbenchRunModeExamples >> thePreferredRunModeAppliesToAnAgentAddedToAProfileWithoutOne [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.21 the Preferred run mode is also the run mode of an agent added to a request of a profile without an agent; listProfiles reports, as launchRunMode, where a launch with each profile runs its agent now'>
	| aWorkbench aRequest aSummary |
	aWorkbench := self acpExamples workbenchWithNpm: #installs.
	self assert: (aWorkbench changeSettingAt: #preferredRunMode to: 'acp') isNil.
	aRequest := GtLWorkSessionRequest
			workbench: aWorkbench
			profile: (aWorkbench profileNamed: 'Image only').
	self assert: aRequest hasAgent not.
	aRequest useAgentKindChoice: #claudeCode.
	self assert: aRequest runModeChoice equals: #acp.
	aSummary := GtLProfileSummary new
			setProfile: (aWorkbench profiles detect: [ :each | each hasAgent ])
			in: aWorkbench.
	self assert: aSummary launchRunMode equals: 'acp'.
	^ aRequest
]

{ #category : 'examples - settings' }
GtLWorkbenchRunModeExamples >> thePreferredRunModeFillsANewRequest [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.21 the workbench setting Preferred run mode, Terminal by default or ACP, an empty value being the default, is the run mode of a new request whose agent can run in it: a profile names no run mode, and a run mode chosen in the form is a change from the starting point'>
	| aWorkbench aProfile aRequest |
	aWorkbench := self acpExamples workbenchWithNpm: #installs.
	aProfile := aWorkbench profileNamed: 'Fake installation + Claude'.
	self assert: aProfile template runMode isNil.
	self assert: aWorkbench settings preferredRunMode equals: #terminal.
	aRequest := GtLWorkSessionRequest workbench: aWorkbench profile: aProfile.
	self assert: aRequest runModeChoice equals: #terminal.
	self assert: aRequest changesFromProfile isEmpty.
	self assert: (aWorkbench changeSettingAt: #preferredRunMode to: 'acp') isNil.
	aRequest := GtLWorkSessionRequest workbench: aWorkbench profile: aProfile.
	self assert: aRequest runModeChoice equals: #acp.
	self assert: aRequest changesFromProfile isEmpty.
	aRequest useRunModeChoice: #terminal.
	self assert: aRequest changesFromProfile equals: #('Terminal').
	self
		assert: ((aWorkbench changeSettingAt: #preferredRunMode to: 'nowhere')
				includesSubstring: 'no run mode').
	self assert: aWorkbench settings preferredRunMode equals: #acp.
	self assert: (aWorkbench changeSettingAt: #preferredRunMode to: '') isNil.
	self assert: aWorkbench settings preferredRunMode equals: #terminal.
	^ aRequest
]

{ #category : 'examples - settings' }
GtLWorkbenchRunModeExamples >> thePreferredRunModeKeepsTheRunModeOfAnAgentThatCannotRunInIt [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.21 the Preferred run mode does not apply to a profile whose agent cannot run in it: the agent runs in the first run mode it can run in, and the form says why'>
	| aWorkbench aSpec aRequest |
	aWorkbench := self acpExamples workbenchWithNpm: #installs.
	self assert: (aWorkbench changeSettingAt: #preferredRunMode to: 'acp') isNil.
	aSpec := GtLWorkbenchExamples new fakeProfile template.
	aSpec agent kind: GtLScriptAgentKind new.
	aWorkbench
		addProfile: (GtLWorkbenchProfile
				name: 'Fake installation + script agent'
				description: 'For examples'
				template: aSpec).
	aRequest := GtLWorkSessionRequest
			workbench: aWorkbench
			profile: (aWorkbench profileNamed: 'Fake installation + script agent').
	self
		assert: (aRequest notes
				anySatisfy: [ :each | each includesSubstring: 'cannot run through ACP' ]).
	self assert: aRequest runModeChoice equals: #terminal.
	self assert: aRequest changesFromProfile isEmpty.
	^ aRequest
]

{ #category : 'examples - ui' }
GtLWorkbenchRunModeExamples >> theRunsInRowFollowsAChangeMadeElsewhere [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.19 the expanded Runs in row shows where the agent runs after a change made elsewhere, by a script or by a start in the other run mode that failed after its commit point, with the refusals of its choices read again'>
	| aWorkSession aScripter anExpander theShownModes |
	aWorkSession := self stoppedTerminalWorkSession.
	aScripter := GtLWorkbenchScripterExamples new toolOn: aWorkSession.
	anExpander := (GtLWorkbenchScripterExamples new headerIn: aScripter)
			agentProperties.
	theShownModes := [ aScripter pulseUntilReady.
		((anExpander query // BrLabel) all , (anExpander query // BrEditor) all
			collect: [ :each | each text asString ])
			select: [ :each | each = 'Terminal' or: [ each = 'ACP' ] ] ].
	aScripter
		doStep: [ :aStep | 
			aStep
				label: 'Expand the next-run properties';
				block: [ anExpander expand ] ].
	self assert: theShownModes value asArray equals: #('Terminal').
	aScripter
		doStep: [ :aStep | 
			aStep
				label: 'Change where the agent runs by a script';
				block: [ self assert: (aWorkSession changeRunModeTo: #acp) isDone ] ].
	self assert: theShownModes value asArray equals: #('ACP').
	aScripter
		doStep: [ :aStep | 
			aStep
				label: 'Change back by a script';
				block: [ self assert: (aWorkSession changeRunModeTo: #terminal) isDone ] ].
	self assert: theShownModes value asArray equals: #('Terminal').
	(self acpExamples acpImageOf: aWorkSession workbench)
		failWith: 'the adapter did not start'.
	aScripter
		doStep: [ :aStep | 
			aStep
				label: 'A start through ACP that fails after its commit point';
				block: [ self
						assert: (aWorkSession sendPrompt: 'Through ACP' runningIn: #acp) isDone not ] ].
	aScripter
		doStep: [ :aStep | 
			aStep
				label: 'Stop the image';
				block: [ aWorkSession stopImage ] ].
	self assert: aWorkSession runMode formChoice equals: #acp.
	self assert: theShownModes value asArray equals: #('ACP').
	self
		assert: ((anExpander sessionProperties configOptions
				detect: [ :each | (each at: 'id') = 'runsIn' ]) at: 'currentValue')
		equals: 'acp'.
	^ aScripter
]

{ #category : 'examples - change' }
GtLWorkbenchRunModeExamples >> theRunsInRowOfALiveRunKeepsItsCommentShortAndItsReasonAsATooltip [
	<gtExample>
	<return: #GtLAgentSessionProperty>
	<gtLRequirement: 'agent-workbench/request-9.19 while an agent run is alive the header''s Runs in row says only after this run, so that its value stays whole in a narrow tool; the reason, at the next start once this run has ended and why, is the tooltip of that comment'>
	| aWorkSession aRow aComment |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aRow := (GtLNextRunProperties workSession: aWorkSession) readOnlyRows
			detect: [ :each | each key = #runsIn ].
	self assert: aRow valueText equals: 'Terminal'.
	self assert: aRow changes equals: 'after this run'.
	self
		assert: aRow changesReason
		equals: 'at the next start, once this run has ended ('
				, aWorkSession status noAgentRunRefusal , ')'.
	aComment := (GtLAgentSessionPropertiesExpander new newRowFor: aRow) children
			last.
	self assert: aComment text asString equals: 'after this run'.
	self
		assert: (aComment aptitude actors
				anySatisfy: [ :each | each isKindOf: BrGlamorousWithExplicitTooltipAptitude ]).
	^ aRow
]

{ #category : 'examples - settings' }
GtLWorkbenchRunModeExamples >> theSettingsViewOffersThePreferredRunModeAsChoices [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.21 the Settings view offers the Preferred run mode as two choices, Terminal and ACP, the current one active; a click on a choice sets it'>
	| aWorkbench aSetting anEditor theToggles |
	aWorkbench := self acpExamples workbenchWithNpm: #installs.
	aSetting := GtLWorkbenchSettings named: #preferredRunMode ifNone: [ nil ].
	anEditor := GtLSettingEditorElement setting: aSetting workbench: aWorkbench.
	self assert: anEditor class equals: GtLChoiceSettingEditorElement.
	theToggles := (anEditor choices query // BrToggle) all.
	self
		assert: (theToggles collect: [ :each | each id asSymbol ]) asArray
		equals: #(#'setting-preferredRunMode-terminal' #'setting-preferredRunMode-acp').
	self
		assert: (theToggles select: [ :each | each isActivated ]) asArray
		equals: {theToggles first}.
	self assert: (aWorkbench changeSettingAt: #preferredRunMode to: 'acp') isNil.
	anEditor := GtLSettingEditorElement setting: aSetting workbench: aWorkbench.
	theToggles := (anEditor choices query // BrToggle) all.
	self
		assert: (theToggles select: [ :each | each isActivated ]) asArray
		equals: {theToggles last}.
	self
		assert: (theToggles collect: [ :each | each label asString ]) asArray
		equals: #('Terminal' 'ACP').
	theToggles first activate.
	self assert: aWorkbench settings preferredRunMode equals: #terminal.
	self
		assert: ((GtLCanonicalJson readFile: aWorkbench layout settingsFile)
				at: 'preferredRunMode')
		equals: 'terminal'.
	theToggles last activate.
	self assert: aWorkbench settings preferredRunMode equals: #acp.
	^ anEditor
]

{ #category : 'examples - spec' }
GtLWorkbenchRunModeExamples >> theSpecRecordsNoProfile [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-1 a spec, not a profile name: a work session records no profile name or digest; a profile is only where a request starts from'>
	| aWorkSession aDescriptor |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aDescriptor := STONJSON
			fromString: (aWorkSession fileNamed: 'session.json') contents.
	self assert: ((aDescriptor at: 'spec') includesKey: 'profile') not.
	self assert: (aWorkSession spec respondsTo: #profileName) not.
	self
		assert: (aWorkSession overviewRows noneSatisfy: [ :each | each label = 'Profile' ]).
	self assert: (aWorkSession spec printString includesSubstring: 'profile') not.
	^ aWorkSession
]

{ #category : 'examples - change' }
GtLWorkbenchRunModeExamples >> theStartInAnotherRunModeBeginsWithTheChange [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.19 the plan of a start in another run mode shows the change: right after the guard that no image runs, the check of the run mode and the write of session.json, before the agent configuration is rendered'>
	| aWorkSession anItem theLabels |
	aWorkSession := self stoppedTerminalWorkSession.
	anItem := (aWorkSession otherRunModeMenuItemsOf: #startAndContinue) first.
	self assert: anItem label equals: 'Start and continue through ACP'.
	self assert: anItem isAllowed.
	theLabels := (anItem plan steps collect: [ :each | each label ]) asArray.
	self
		assert: (theLabels first: 4)
		equals: {GtLCheckNoLiveImageAction new label.
				GtLCheckRunModeAction new label.
				GtLChangeRunModeAction new label.
				'Reserve ports'}.
	self
		assert: (theLabels indexOf: 'Render the agent configuration')
				> (theLabels indexOf: GtLChangeRunModeAction new label).
	self assert: (theLabels includes: 'Provision the ACP adapter').
	self
		assert: ((aWorkSession headerMenuItems collect: [ :each | each label ])
				includes: 'Start and continue in Terminal').
	self
		assert: (aWorkSession headerMenuItems noneSatisfy: [ :each | each runModeChoice notNil ]).
	^ anItem
]

{ #category : 'examples - settings' }
GtLWorkbenchRunModeExamples >> theWorkbenchAgentRunsInATerminalWhateverThePreferredRunMode [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.21 the workbench agent runs in a terminal, from its wrapper script, whatever the Preferred run mode; a request of its profile follows the preference'>
	| aWorkbench anAgent |
	aWorkbench := self acpExamples workbenchWithNpm: #installs.
	self assert: (aWorkbench changeSettingAt: #preferredRunMode to: 'acp') isNil.
	anAgent := aWorkbench workbenchAgent.
	self assert: anAgent profile notNil.
	self assert: anAgent spec runMode formChoice equals: #terminal.
	self
		assert: (GtLWorkSessionRequest workbench: aWorkbench profile: anAgent profile)
				runModeChoice
		equals: #acp.
	^ anAgent spec
]
