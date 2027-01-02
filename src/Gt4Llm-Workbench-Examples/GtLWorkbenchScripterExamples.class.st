"
I test the workbench UI with BlScripter, driving the real elements on fake workbenches (in memory, with fake processes).

My work sessions come from {{gtClass:GtLWorkbenchExamples}} (for example {{gtMethod:GtLWorkbenchExamples>>#createdWorkSession}}) and {{gtMethod:GtLWorkbenchScripterExamples>>#workbenchWithTwoSessions}}. They cover:
- the Sessions list ({{gtClass:GtLWorkbenchListElement}}): it shows a row per work session, asks an update only of the row whose work session changed, and opens the work session tool on a selection ({{gtMethod:GtLWorkbenchScripterExamples>>#listShowsWorkSessions}})
- the work session tool ({{gtClass:GtLWorkSessionToolElement}}): its toolbar and menus offer only what the state allows, it shows an operation's progress with Cancel, and its views follow the state ({{gtMethod:GtLWorkbenchScripterExamples>>#gatedToolbarPerState}})
- the header of Claude in Terminal: it shows the settings of the run, a change for the next run, and the context used, estimated from the transcript ({{gtMethod:GtLWorkbenchScripterExamples>>#headerShowsTheTerminalSessionPropertiesForTheNextRun}})
- the Chat: it shows the first prompt up to the answer, and Answer the agent answers by its buttons ({{gtMethod:GtLWorkbenchScripterExamples>>#createdToolShowsTheChatFromThePromptToTheAnswer}})
- the New session form and dropdown: a profile fills the settings, the form validates on every change, and Create makes one work session, also when clicked twice ({{gtMethod:GtLWorkbenchScripterExamples>>#requestFormTypedIntoValidatesAndCreates}})
- the Workbench tool: its views list and open work sessions, Settings are edited and persisted, and it serves the tools of the workbench agent; Delete unused sessions runs after its plan ({{gtMethod:GtLWorkbenchScripterExamples>>#workbenchToolListsAndOpensWorkSessions}})
- the Work sessions card of GT's Start section ({{gtClass:GtLStartCardElement}}): it lists the work sessions newest first, says what it can when it lists none (no work sessions, a read-only or agent image, a failed activation), and a card saved in a world follows the workbench of the next image start ({{gtMethod:GtLWorkbenchScripterExamples>>#startCardListsTheWorkSessionsNewestFirst}})

My support methods (a tool or a list in a pager, its header and form, clicks in menus, {{gtMethod:GtLWorkbenchScripterExamples>>#assertNoRenderingErrorsIn:}}) are used by the other UI examples, such as {{gtClass:GtLWorkSessionViewsExamples}} and {{gtClass:GtLWorkbenchActionsExamples}}, so a change to them affects those too. Two examples run their operation in the background and wait for it up to a few seconds.

{{gtExample:GtLWorkbenchScripterExamples>>#startCardListsTheWorkSessionsNewestFirst|codeExpanded=false|previewExpanded=true|previewHeight=400}}

{{gtExample:GtLWorkbenchScripterExamples>>#workbenchToolListsAndOpensWorkSessions|codeExpanded=false|previewExpanded=true|previewHeight=400}}
"
Class {
	#name : 'GtLWorkbenchScripterExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-UI',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'UI'
}

{ #category : 'tool' }
GtLWorkbenchScripterExamples >> aDeletedWorkSessionReadsDeletedAndOffersNothing [
	"A work session tool left open while its work session is deleted: the badge says Deleted, the header offers no button and no menu, and the composer says that it was deleted. A deleted work session that read Stopped offered Start and continue, which the core then refused."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.7 a script that keeps a work session after its Delete gets "this work session was deleted" from every operation and every wait, never a step that fails on a path'>
	| aWorkSession aScripter aHeader theMenus |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aScripter := self toolOn: aWorkSession.
	aHeader := self headerIn: aScripter.
	theMenus := [ #(#'work-session-lifecycle' #'work-session-actions')
			collect: [ :anId | (aHeader query // anId) anyOne isVisible ] ].
	self assert: theMenus value equals: #(true true).
	self assert: aWorkSession delete isDone.
	aScripter pulseUntilReady.
	self assert: aWorkSession status state equals: GtLWorkSessionState deleted.
	self assert: aWorkSession status reason equals: 'this work session was deleted'.
	self assert: aWorkSession statusBadge label equals: 'Deleted'.
	self assert: aHeader toolbarIds isEmpty.
	self assert: theMenus value equals: #(false false).
	self
		assert: aWorkSession promptRefusalText
		equals: 'This work session was deleted.'.
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchScripterExamples >> aLeaseHolderThatWentStaleLetsTheUiWriteAfterTheNextCheck [
	"Another GT image holds the lease, then stops renewing it. Its lock is the same in the file and in what the workbench noted, but the next check after it went stale announces the change, and the tool and the card become writable again."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.5 the open Workbench tool and Work sessions card say the workbench is read-only once its next check found another GT image holding the lease; the UI process reads no file for it'>
	| aWorkbench aTool aCard aToolScripter aCardScripter theAnnouncements aFile |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	theAnnouncements := OrderedCollection new.
	aWorkbench announcer
		when: GtLWorkbenchLeaseChanged
		do: [ :anAnnouncement | theAnnouncements add: anAnnouncement ]
		for: self.
	aTool := (GtLWorkbenchToolElement new workbench: aWorkbench) vExact: 400.
	aCard := GtLStartCardElement newInHomeFor: aWorkbench.
	aToolScripter := BlScripter new
			extent: 1200 @ 800;
			element: aTool;
			yourself.
	aCardScripter := BlScripter new
			extent: 600 @ 600;
			element: aCard;
			yourself.
	aFile := aWorkbench lease file.
	aFile parent ensureCreateDirectory.
	GtLCanonicalJson
		write: (Dictionary new
				at: 'holderId' put: 'another';
				at: 'vmSessionId' put: 'vm-another';
				at: 'imageDirectory' put: '/elsewhere';
				at: 'heartbeat' put: aWorkbench system now printString;
				yourself)
		toFile: aFile.
	self assert: aWorkbench mayWrite not.
	aToolScripter pulseUntilReady.
	aCardScripter pulseUntilReady.
	self
		assert: (aTool noteText includesSubstring: GtLWorkbenchLease anotherWorkbenchImageText).
	self
		assert: (aCard shownNoteText
				includesSubstring: GtLWorkbenchLease anotherWorkbenchImageText).
	self assert: theAnnouncements size equals: 1.
	aWorkbench system clock advance: aWorkbench settings monitorPeriod * 7.
	self assert: aWorkbench mayWrite.
	self assert: theAnnouncements size equals: 2.
	aToolScripter pulseUntilReady.
	aCardScripter pulseUntilReady.
	self assert: (self inTheUiProcess: [ aWorkbench readOnlyReason ]) isNil.
	self
		assert: (aTool noteText includesSubstring: GtLWorkbenchLease anotherWorkbenchImageText)
				not.
	self
		assert: (aCard shownNoteText
				includesSubstring: GtLWorkbenchLease anotherWorkbenchImageText) not.
	self assert: (aTool query // #newSession) anyOne isEnabled.
	^ aToolScripter
]

{ #category : 'support' }
GtLWorkbenchScripterExamples >> accept: aValue for: anId in: aPropertiesExpander [
	"As the Accept button of gt4llm's configuration form in the expander does: the form sends the changed option to the properties it edits."

	| aForm aMemento |
	aForm := GtLACPSessionConfigurationForm new
			session: aPropertiesExpander sessionProperties;
			configOptions: aPropertiesExpander sessionProperties configOptions;
			yourself.
	aMemento := aForm mementoClass
			model: aForm
			description: aForm magritteDescription.
	aMemento
		write: aValue
		using: (aMemento magritteDescription children
				detect: [ :each | (each propertyAt: #acpConfigId) = anId ]).
	aForm acceptMemento: aMemento
]

{ #category : 'examples - settings' }
GtLWorkbenchScripterExamples >> agentHomeComesFromTheSettingNeverFromTheWorkbenchImagesHome [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-7.6 agent-workbench/client-11.4 an agent runs with the user''s HOME: the agentHome setting (edited in the Settings view, persisted), else the home of the account; never the HOME of the workbench image, which a copied or headless workbench image may have changed'>
	| aWorkbench aWorkSession aScripter |
	self
		assert: GtLWorkbenchSystem new agentHome fullName
		equals: GtLHost current account homePath.
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkbench system inheritedEnvironment
		at: 'HOME'
		put: '/copies/workbenchImage/home'.
	aWorkSession := (aWorkbench
			create: (GtLWorkbenchExamples new requestIn: aWorkbench)) workSession.
	self
		assert: (aWorkSession resolvedAgentEnvironment at: 'HOME')
		equals: aWorkbench system agentHome fullName.
	aScripter := self
			scripterOn: aWorkbench gtDefaultInspectorTool
			model: aWorkbench.
	self openTab: 'Settings' ofTheLastPageIn: aScripter.
	self
		type: '/Users/someone'
		into: #'setting-agentHome'
		in: aScripter.
	self click: #'set-agentHome' in: aScripter.
	self assert: aWorkbench readSettings agentHome equals: '/Users/someone'.
	self
		assert: (aWorkSession resolvedAgentEnvironment at: 'HOME')
		equals: '/Users/someone'.
	self
		assert: ((aWorkbench
				resolvedAgentEnvironmentFor: aWorkbench workbenchAgent profile template)
				at: 'HOME')
		equals: '/Users/someone'.
	self assert: aWorkSession agentHome fullName equals: '/Users/someone'.
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples - agent' }
GtLWorkbenchScripterExamples >> answerAgentFromTheActionsMenuAnswersByItsButtons [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.8 Answer the agent in the Actions menu opens the Requests page next to the tool, which reads through the workbench''s scheduler, never in the UI process: what the agent waits for, a subagent''s request named by it, with one button per option as the ACP tab offers them; a click answers with that option, its buttons are disabled while the answer runs, and the page shows the outcome and reads the requests again'>
	| anAcpExamples aWorkSession anAcpImage aScripter aChoice aScheduler |
	anAcpExamples := GtLWorkbenchAcpExamples new.
	aWorkSession := anAcpExamples acpLaunchCapturesTheIdentity.
	anAcpImage := anAcpExamples acpImageOf: aWorkSession workbench.
	anAcpImage askForPermissionOf: 'Designer'.
	aWorkSession workbench monitor probeAll.
	aScripter := self toolOn: aWorkSession.
	self pin: #'work-session-actions' in: aScripter.
	aWorkSession workbench system
		scheduler: (aScheduler := GtLSteppedScheduler new).
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Answer the agent from the Actions menu';
				onSpaceRoot;
				id: #'work-session-action-answerAgent' ].
	aScripter pulseUntilReady.
	self assert: aScripter element pages size equals: 2.
	aChoice := (aScripter element pages last contentElement query // GtInspector)
			anyOne objectHolder object.
	self assert: aChoice requests isNil.
	self
		assert: (aScripter element pages last contentElement query // #'permission-reading') all
				size
		equals: 1.
	[ aScheduler pending notEmpty ] whileTrue: [ aScheduler runNext ].
	aScripter pulseUntilReady.
	self assert: aChoice workSession == aWorkSession.
	self assert: aChoice requests size equals: 1.
	self
		assert: (aScripter element pages last contentElement query // #'permission-option-deny')
				all size
		equals: 1.
	self
		assert: ((aScripter element pages last contentElement query // BrEditor) all
				anySatisfy: [ :each | each text asString includesSubstring: '(asked by the subagent Designer)' ]).
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Allow once';
				onSpaceRoot;
				id: #'permission-option-allow' ].
	aScripter pulseUntilReady.
	self
		assert: (aScripter element pages last contentElement query // #'permission-option-allow')
				anyOne isEnabled not.
	self assert: aChoice outcome equals: 'answering: Allow once for Read directory'.
	[ aScheduler pending notEmpty ] whileTrue: [ aScheduler runNext ].
	aScripter pulseUntilReady.
	self
		assert: anAcpImage permissionAnswers asArray
		equals: {'permission-1' -> 'allow'}.
	self assert: aChoice outcome equals: 'answered: Allow once for Read directory'.
	self
		assert: (aScripter element pages last contentElement query // #'permission-outcome')
				anyOne text asString
		equals: aChoice outcome.
	self
		assert: (aScripter element pages last contentElement query // #'permission-option-allow')
				all isEmpty.
	self
		assert: (aScripter element pages last contentElement query // #'permission-none') all
				size
		equals: 1.
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'support' }
GtLWorkbenchScripterExamples >> assertHandleAtTheTopMiddleOf: aPinnedElement [
	| aHandle |
	aHandle := (aPinnedElement query // BrPopoverPinnedHandleId) anyOne.
	self
		assert: (aHandle boundsInSpace center x - aPinnedElement boundsInSpace center x) abs < 2.
	self
		assert: (aHandle boundsInSpace center y - aPinnedElement boundsInSpace top) abs < 10.
	self assert: (aPinnedElement query // BrPopoverPinnedCloseButtonId) isNotEmpty
]

{ #category : 'fixtures' }
GtLWorkbenchScripterExamples >> assertNoRenderingErrorsIn: aScripter [
	aScripter
		assertStep: [ :aStep | 
			aStep
				label: 'No rendering errors';
				value: [ :aRoot | 
						| theErrors |
						theErrors := OrderedCollection new.
						aRoot
							withAllChildrenBreadthFirstDo: [ :each | 
								each errorHandler hasError
									ifTrue: [ theErrors addAll: each errorHandler errors ] ].
						theErrors asArray ]
					equals: [ #() ] ]
]

{ #category : 'examples - agent properties' }
GtLWorkbenchScripterExamples >> changingATerminalPropertyAppliesToTheNextRun [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.7 a property of Claude in Terminal changed in the header is written into the work session''s spec and applies to the next run: the header shows the running value with the next one, and the next Continue starts with it'>
	| aWorkSession aScripter anExpander aRun aScript |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aScripter := self toolOn: aWorkSession.
	anExpander := (self headerIn: aScripter) agentProperties.
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Expand the agent properties';
				id: #'header-agent-properties' ].
	self assert: anExpander isExpanded.
	self assert: (anExpander query // #'acp-configuration-form') all size equals: 1.
	self
		accept: 'high'
		for: 'effort'
		in: anExpander.
	aScripter pulseUntilReady.
	self assert: anExpander sessionProperties failureText isNil.
	self
		assert: aWorkSession descriptorFile onDisk spec agentKind settings effort
		equals: 'high'.
	self
		assert: ((anExpander query // #'header-agent-note') anyOne text asString
				includesSubstring: 'apply to the next run').
	anExpander collapse.
	aScripter pulseUntilReady.
	self
		assert: (anExpander query // #'header-agent-effort') anyOne text asString
		equals: 'default'.
	self
		assert: (anExpander query // #'header-agent-effort-next') anyOne text asString
		equals: 'next run: high'.
	self assert: aWorkSession stopAgent isDone.
	self
		assert: (aWorkSession launch: (GtLAgentLaunch continueConversationWith: 'Go on')) isDone.
	aRun := aWorkSession agent currentRun.
	aScript := (aWorkSession fileNamed: 'launch-' , aRun launchId , '.sh') contents.
	self assert: (aScript includesSubstring: ' --effort high ').
	self assert: (aRun agentSettings at: 'effort') equals: 'high'.
	aScripter pulseUntilReady.
	self assert: (anExpander query // #'header-agent-effort-next') all isEmpty.
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchScripterExamples >> chatComposerStartsAConversationOnTheChosenMcpServer [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.8 agent-workbench/request-4.4 from the tool: type a prompt, start a new conversation on the second MCP server; the agent launches of the removed prompt bar are in the Chat composer'>
	| aWorkSession aScripter aComposer |
	aWorkSession := GtLWorkbenchExamples new startedSecondMcpServer.
	aWorkSession stopAgent.
	aScripter := self toolOn: aWorkSession.
	aComposer := (aScripter element query // GtLAgentComposerElement) anyOne.
	self assert: aComposer sendChoice id equals: #continueConversation.
	self
		assert: aComposer otherChoiceIds asArray
		equals: #(#'chat-newConversation-mcp' #'chat-newConversation-mcp-2').
	self
		assert: aComposer runModeChoiceIds asArray
		equals: #(#'chat-continueConversation-acp' #'chat-newConversation-mcp-acp' #'chat-newConversation-mcp-2-acp').
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Focus the chat input';
				id: #'chat-input' ].
	aScripter
		typeStep: [ :aStep | 
			aStep
				label: 'Type the prompt';
				text: 'Review the tests' ].
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'New conversation on mcp-2';
				id: #'chat-newConversation-mcp-2' ].
	aScripter pulseUntilReady.
	self assert: aWorkSession agent conversations size equals: 2.
	self
		assert: aWorkSession agent currentRun mcpServers serviceNames asArray
		equals: #('mcp-2').
	self
		assert: (aWorkSession agent currentRun prompt includesSubstring: 'Review the tests').
	self assert: aComposer prompt isEmpty.
	self assert: aComposer otherChoiceIds isEmpty.
	self assert: aComposer sendButton isEnabled not.
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'tool' }
GtLWorkbenchScripterExamples >> chatShowsQuestionsAnswersAndWork [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.2 the Chat view shows each question and answer with an overview of the work in a collapsed expander; expanded, it lists the tool calls, and a click on a call opens it'>
	| aWorkSession aScripter theTurns aViews |
	aViews := GtLWorkSessionViewsExamples new.
	aWorkSession := GtLWorkbenchExamples new workSessionWithConversation.
	aScripter := self
			scripterOn: aWorkSession gtDefaultInspectorTool
			model: aWorkSession.
	aScripter
		clickStep: [ :s | 
			s
				label: 'Open the Chat tab';
				onChildFromBlock: [ :anElement | (anElement query // BrTab) all detect: [ :each | each label asString = 'Chat' ] ] ].
	aScripter pulseUntilReady.
	theTurns := aViews turnElementsIn: aScripter element.
	self assert: theTurns size equals: 2.
	self
		assert: theTurns first turn promptText
		equals: 'Fix the debugger stack filter'.
	self
		assert: (aViews answerTextOf: theTurns first)
		equals: 'Fixed: the filter now keeps the example frames.'.
	self
		assert: (((theTurns first query // #'session-chat-work-badge') all
				collect: [ :each | each text asString ]) includes: '1 failed').
	self
		assert: ((aViews agentDetailsOf: theTurns first) includesSubstring: '30 s').
	self assert: ((aViews agentDetailsOf: theTurns second) endsWith: 'working…').
	aViews expandWorkOf: theTurns first in: aScripter.
	self assert: (theTurns first query // #'session-chat-tool-call') all notEmpty.
	aScripter
		clickStep: [ :s | 
			s
				label: 'Open the first tool call of the first turn';
				onChildFromBlock: [ :anElement | (theTurns first query // #'session-chat-tool-call') all first ] ].
	aScripter pulseUntilReady.
	self assert: aScripter element pages size equals: 2.
	self
		assert: (GtLImageToolCallExamples new objectOfTheLastPageIn: aScripter) class
		equals: GtLSessionChatToolCall.
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'support' }
GtLWorkbenchScripterExamples >> chatTurnsIn: aScripter [
	^ GtLWorkSessionViewsExamples new
		turnElementsIn: aScripter element pages last contentElement
]

{ #category : 'support' }
GtLWorkbenchScripterExamples >> click: anId in: aScripter [
	aScripter
		clickStep: [ :s | 
			s
				label: 'Click ' , anId;
				id: anId ].
	aScripter pulseUntilReady
]

{ #category : 'support' }
GtLWorkbenchScripterExamples >> clickInSpace: anId in: aScripter [
	"For an element of a dropdown, which the space holds outside aScripter's element."

	aScripter
		clickStep: [ :s | 
			s
				label: 'Click ' , anId;
				onSpaceRoot;
				id: anId ].
	aScripter pulseUntilReady
]

{ #category : 'support' }
GtLWorkbenchScripterExamples >> clickLifecycleAction: aKey in: aScripter [
	"Through the header's Lifecycle dropdown, as a user does: open it by its button, click the item of the kind, or for a kind that shows its plan first, hover it and Run in its submenu."

	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Open the Lifecycle dropdown';
				id: #'work-session-lifecycle' ].
	aScripter pulseUntilReady.
	(aScripter model workbench registry kindAt: aKey) showsItsPlan
		ifFalse: [ aScripter
				clickStep: [ :aStep | 
					aStep
						label: 'Click ' , aKey , ' in the Lifecycle dropdown';
						onSpaceRoot;
						id: (#'work-session-action-' , aKey) asSymbol ] ]
		ifTrue: [ aScripter
				mouseMoveOverStep: [ :aStep | 
					aStep
						label: 'Hover ' , aKey , ' in the Lifecycle dropdown: its submenu shows the plan';
						onSpaceRoot;
						id: (#'work-session-action-' , aKey) asSymbol ].
			aScripter pulseUntilReady.
			aScripter
				clickStep: [ :aStep | 
					aStep
						label: 'Run the plan in the submenu of ' , aKey;
						onSpaceRoot;
						id: #'plan-run' ] ].
	aScripter pulseUntilReady.
	^ aScripter

]

{ #category : 'support' }
GtLWorkbenchScripterExamples >> clickMenuItem: anItemId of: aMenuId in: aScripter [
	aScripter
		clickStep: [ :s | 
			s
				label: 'Open the menu ' , aMenuId;
				id: aMenuId ].
	aScripter
		clickStep: [ :s | 
			s
				label: 'Click ' , anItemId;
				onSpaceRoot;
				id: anItemId ].
	aScripter pulseUntilReady
]

{ #category : 'examples - chat' }
GtLWorkbenchScripterExamples >> createdToolShowsTheChatFromThePromptToTheAnswer [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.2 the tool that Create opens has the Chat, Activity, Facts and Descriptor tabs from the start; the Chat shows the first promptText, then the answer'>
	| aWorkbench aScheduler aScripter aWorkSession aTranscript theTabs |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aScheduler := GtLSteppedScheduler new.
	aWorkbench system scheduler: aScheduler.
	aScripter := self
			scripterOn: (GtInspectorTool forObject: (GtLWorkbenchExamples new requestIn: aWorkbench))
			model: aWorkbench.
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Create';
				id: #create ].
	aScripter pulseUntilReady.
	aWorkSession := aWorkbench workSessions anyOne.
	theTabs := self tabLabelsOfTheLastPageIn: aScripter.
	self
		assert: (#('Chat' 'Activity' 'Probe' 'Descriptor')
				allSatisfy: [ :each | theTabs includes: each ]).
	self openTab: 'Chat' ofTheLastPageIn: aScripter.
	self assert: (self chatTurnsIn: aScripter) isEmpty.
	aScheduler runNext.
	aScripter pulseUntilReady.
	self assert: (self chatTurnsIn: aScripter) size equals: 1.
	self
		assert: (self chatTurnsIn: aScripter) first turn promptText
		equals: 'Reply with the word READY and nothing else.'.
	aTranscript := aWorkSession agentHome / 'transcript.jsonl'.
	aTranscript
		writeStreamDo: [ :aStream | 
			self readyTranscriptLines
				do: [ :each | 
					aStream
						nextPutAll: each;
						lf ] ].
	GtLWorkbenchExamples new
		writeHookRecord: 'sessionstart'
		of: aWorkSession
		data: (Dictionary new
				at: 'session_id' put: aWorkSession agent currentConversation conversationId;
				at: 'transcript_path' put: aTranscript fullName;
				yourself).
	aWorkbench monitor tick.
	aScripter pulseUntilReady.
	self assert: (self chatTurnsIn: aScripter) size equals: 1.
	self
		assert: (GtLWorkSessionViewsExamples new
				answerTextOf: (self chatTurnsIn: aScripter) first)
		equals: 'READY'.
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'tool' }
GtLWorkbenchScripterExamples >> createdWorkSessionToolShowsBeforeTheFirstStep [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-8.1 Create opens the work session tool at once: the work session has its colours before any step runs, and keeps them'>
	| aWorkbench aScheduler aWorkSession aColorName aScripter aTool |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aScheduler := GtLSteppedScheduler new.
	aWorkbench system scheduler: aScheduler.
	aWorkSession := (aWorkbench
			create: (aWorkbench newRequest
					title: 'Fix the parser';
					yourself)) workSession.
	self assert: aWorkSession isBusy.
	aColorName := aWorkSession appearance colorName.
	aScripter := self
			scripterOn: aWorkSession gtDefaultInspectorTool
			model: aWorkSession.
	aTool := (aScripter element query // GtLWorkSessionToolElement) anyOne.
	self
		assert: aTool header background paint color
		equals: aWorkSession appearance tint.
	self assertNoRenderingErrorsIn: aScripter.
	aScheduler runNext.
	aScripter pulseUntilReady.
	self assert: aWorkSession isBusy not.
	self assert: aWorkSession appearance colorName equals: aColorName.
	self
		assert: aTool header background paint color
		equals: aWorkSession appearance tint.
	^ aScripter
]

{ #category : 'examples - workbench' }
GtLWorkbenchScripterExamples >> deleteUnusedConfirmsOnlyTheSessionsItShowed [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-14 agent-workbench/client-14.3 Confirm in Delete unused sessions… submits one Delete unused operation whose children delete exactly the work sessions it showed, with the plans it showed; a session that became unused after the plan was shown stays'>
	| aFirst aWorkbench aSecond aScripter anElement theTexts thePlans |
	aFirst := GtLWorkbenchExamples new stoppedWorkSession.
	aWorkbench := aFirst workbench.
	aWorkbench system clock advance: 3 days.
	aSecond := (aWorkbench create: (GtLWorkbenchExamples new requestIn: aWorkbench))
			workSession.
	self assert: aSecond stopAgent isDone.
	self assert: aSecond stopImage isDone.
	self assert: aSecond name ~= aFirst name.
	aWorkbench system clock advance: 5 days.
	aScripter := self
			scripterOn: aWorkbench gtDefaultInspectorTool
			model: aWorkbench.
	self
		openSubmenu: #'workbench-delete-unused'
		of: #'workbench-actions'
		in: aScripter.
	aScripter
		assertStep: [ :s | 
			s
				label: 'The plan names the first session';
				onSpaceRoot;
				exists;
				id: (#unused , aFirst name) asSymbol ].
	anElement := (aScripter space root query // GtLDeleteUnusedElement) anyOne.
	theTexts := (anElement children select: [ :each | each isKindOf: BrLabel ])
			collect: [ :each | each text asString ].
	self assert: (theTexts includes: aFirst name).
	self assert: (theTexts includes: aSecond name) not.
	thePlans := anElement previewedPlans.
	self assert: thePlans size equals: 1.
	self assert: thePlans first isPlan.
	aWorkbench system clock advance: 3 days.
	self
		assert: (aWorkbench unusedSince: aWorkbench system now - aWorkbench unusedAge) size
		equals: 2.
	aScripter
		clickStep: [ :s | 
			s
				label: 'Confirm';
				onSpaceRoot;
				id: #confirm ].
	aScripter pulseUntilReady.
	self assert: aFirst directory exists not.
	self assert: aSecond directory exists.
	self
		assert: (aWorkbench workSessions collect: [ :each | each name ]) asArray
		equals: {aSecond name}.
	self
		assert: anElement operation isDone
		description: [ anElement operation summary ].
	self
		assert: ((aWorkbench childOperationsOf: anElement operation)
				collect: [ :each | (each plan steps collect: [ :aStep | aStep label ]) asArray ])
				asArray
		equals: {(thePlans first plan steps collect: [ :aStep | aStep label ]) asArray}.
	self
		assert: (aFirst submissions history
				includes: (aWorkbench childOperationsOf: anElement operation) first).
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'fixtures' }
GtLWorkbenchScripterExamples >> dropdownFormIn: aScripter [
	^ (aScripter space root query // GtLWorkSessionRequestElement) anyOne
]

{ #category : 'examples' }
GtLWorkbenchScripterExamples >> failedStartIsInspectableFromTheHeader [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.8 a failed operation is inspectable from the header: its failure line opens it on its Failure tab, each step row opens its step, and Debug stays inside the header'>
	| aWorkSession aStart aScripter aHeader aFailureLine aDebug aPage |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aWorkSession system host processes imageBehavior: #exitsAtOnce.
	aStart := aWorkSession submitOperation: #startImage.
	self assert: aStart isFailed.
	aScripter := self toolOn: aWorkSession.
	aHeader := self headerIn: aScripter.
	aFailureLine := (aHeader query // #'progress-failure') anyOne.
	self assert: aFailureLine text asString equals: aStart reason lines first.
	aDebug := (aHeader query // #debug) anyOne.
	self assert: aDebug width > 30.
	self
		assert: aDebug boundsInSpace right
				<= (aHeader boundsInSpace right - aHeader padding right).
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Open the failed operation from its failure line';
				id: #'progress-failure' ].
	aScripter pulseUntilReady.
	self assert: aScripter element pages size equals: 2.
	aPage := aScripter element pages last contentElement.
	self assert: (aPage query // GtInspector) anyOne objectHolder object == aStart.
	self
		assert: (((aPage query // BrTab) all select: [ :each | each viewModel isSelected ])
				collect: [ :each | each label asString ]) asArray last
		equals: 'Failure'.
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Open the first step';
				id: #'progress-step-1' ].
	aScripter pulseUntilReady.
	self assert: aScripter element pages size equals: 2.
	self
		assert: (aScripter element pages last contentElement query // GtInspector) anyOne
				objectHolder object = aStart steps first.
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples - request' }
GtLWorkbenchScripterExamples >> formCreateClickedTwiceMakesOneSession [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-14.2 agent-workbench/request-3.8 the request form hosted in the inspector shows a fresh preview after Create and enables Create only after the next edit, so two clicks make one work session that is not busy and keeps no image place'>
	| aWorkbench aScripter aForm aFirstPreview aWorkSession |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aScripter := self
			scripterOn: (GtInspectorTool forObject: aWorkbench newRequest)
			model: aWorkbench.
	aForm := self formIn: aScripter.
	aFirstPreview := aForm previewed.
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Create';
				id: #create ].
	aScripter pulseUntilReady.
	self assert: aFirstPreview isDone description: [ aFirstPreview summary ].
	self assert: aForm previewed ~~ aFirstPreview.
	self assert: aForm isCreateEnabled not.
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Create again';
				id: #create ].
	aScripter pulseUntilReady.
	self assert: aWorkbench workSessions size equals: 1.
	aWorkSession := aWorkbench workSessions first.
	self assert: aWorkSession == aFirstPreview workSession.
	self assert: aWorkSession submissions current isNil.
	self assert: aFirstPreview isDone description: [ aFirstPreview summary ].
	self assert: aWorkbench imageRunningLimit admitted isEmpty.
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'form' }
GtLWorkbenchScripterExamples >> formIn: aScripter [
	"The form with all its sections open, so a step reaches every field."

	| aForm |
	aForm := (aScripter element query // GtLWorkSessionRequestElement) anyOne.
	aForm expandAllSections.
	aScripter pulseUntilReady.
	^ aForm

]

{ #category : 'tool' }
GtLWorkbenchScripterExamples >> gatedToolbarPerState [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-3.9 agent-workbench/client-10.4 agent-workbench/client-9 agent-workbench/request-4.7 the header and the agent launches (the Chat composer) show only the operations the state allows; Stopped allows Refresh image, Update image and Start and continue with a continuable conversation; Shut down is offered where the registry allows it; a running image offers Kill image; the header shows the allowed header kinds (Stop agent; Start and continue and Start image), each also in the Lifecycle dropdown, which offers the lifecycle kinds the state allows'>
	| aWorkSession aScripter aHeader theLaunchIds |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aScripter := self toolOn: aWorkSession.
	aHeader := self headerIn: aScripter.
	theLaunchIds := [ (aWorkSession agentLaunchChoices collect: [ :each | each id ])
			asArray ].
	self assert: aHeader toolbarIds asArray equals: #(#stopAgent).
	self
		assert: aHeader lifecycleIds asArray
		equals: #(#stopAgent #shutdown #stopImage #stopWithoutSaving #killImage #startMcpServer).
	self assert: theLaunchIds value isEmpty.
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Stop the agent';
				id: #stopAgent ].
	aScripter pulseUntilReady.
	self assert: aWorkSession status agentState equals: #ended.
	self assert: aHeader toolbarIds isEmpty.
	self
		assert: aHeader lifecycleIds asArray
		equals: #(#shutdown #stopImage #stopWithoutSaving #killImage #startMcpServer).
	self
		assert: theLaunchIds value
		equals: #(#'newConversation-mcp' #continueConversation #'newConversation-mcp-acp' #'continueConversation-acp').
	self clickLifecycleAction: #stopImage in: aScripter.
	self assert: aWorkSession status state equals: GtLWorkSessionState stopped.
	self
		assert: aHeader toolbarIds asArray
		equals: #(#startAndContinue #startImage).
	self
		assert: aHeader lifecycleIds asArray
		equals: #(#startAndContinue #startImage #refreshImage #updateImage #changeCodePolicy #delete #deleteWithAgentFolder).
	self assert: theLaunchIds value isEmpty.
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchScripterExamples >> headerActionsDropdownIsOnlyTheBurgerIcon [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.7 the header''s Actions dropdown is only the burger icon, with its tooltip; the inspector keeps the label Actions beside GT''s own burger'>
	| aWorkSession aScripter aHeader anActions anInspector |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aScripter := self toolOn: aWorkSession.
	aHeader := self headerIn: aScripter.
	anActions := (aHeader query // #'work-session-actions') anyOne.
	self assert: (anActions query // BlTextElement) all isEmpty.
	self assert: anActions width < 40.
	self
		assert: ((Array
				streamContents: [ :aStream | anActions aptitude allActorsDepthFirstDo: [ :each | aStream nextPut: each ] ])
				anySatisfy: [ :each | each class name includesSubstring: 'Tooltip' ]).
	self
		assert: (aWorkSession gtActionsDropdownFor: GtPhlowAction noAction) tooltipText notEmpty.
	anInspector := self
			scripterOn: (GtInspector forObject: aWorkSession)
			model: aWorkSession.
	self
		assert: ((anInspector element query // #'work-session-actions') anyOne query
				// BlTextElement) anyOne text asString
		equals: 'Actions'.
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchScripterExamples >> headerDetailsLineShowsTheRowProblemsAndWhatTheAgentDoesNow [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.4 with the state and its reason in the title row, the collapsed Details line keeps the rest: the row problems, then what the agent does now unless the title row says it (the running tool)'>
	| aWorkSession aWorkbench aScripter aHeader |
	aWorkSession := GtLWorkSessionViewsExamples new workSessionWithThreeTurns.
	aWorkbench := aWorkSession workbench.
	GtLWorkbenchDescriptorReadExamples new tearDescriptorOf: aWorkSession.
	aWorkbench catalog scan.
	aWorkbench catalog scan.
	aWorkbench monitor probe: aWorkSession.
	self assert: aWorkSession problems notes size equals: 1.
	self assert: aWorkSession nowText notEmpty.
	aScripter := self toolOn: aWorkSession.
	aHeader := self headerIn: aScripter.
	self assert: aWorkSession statusBadge reason equals: aWorkSession nowText.
	self
		assert: aHeader details summaryText
		equals: aWorkSession problems notes first.
	self
		assert: (aHeader details summaryText includesSubstring: aWorkSession status reason) not.
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples - agent properties' }
GtLWorkbenchScripterExamples >> headerEstimatesTheContextUsedOfATerminalRun [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.4 the header shows the context a Claude in Terminal run uses in percent, estimated from the transcript''s latest context size and the window of the run''s settings, marked as an estimate; from 80 % it warns'>
	| aRequest aWorkSession aScripter aHeader |
	aRequest := GtLWorkbenchExamples new request.
	aRequest claudeContextSize: #standard.
	aWorkSession := (aRequest workbench create: aRequest) workSession.
	self
		assert: (aWorkSession
				changeAgentSettings: (aWorkSession spec agentKind settings copy
						contextSize: #extended;
						yourself)) isNil.
	self
		write: (self transcriptLinesUsingContexts: #(46000))
		asTranscriptOf: aWorkSession.
	aWorkSession workbench monitor tick.
	aScripter := self toolOn: aWorkSession.
	aHeader := self headerIn: aScripter.
	self assert: aHeader contextLabel text asString equals: '≈23%'.
	self
		assert: aHeader contextTooltipText
		equals: 'Context used: 46000 of 200000 tokens, estimated from the transcript and the run''s settings'.
	self assert: aWorkSession agent contextUsage level equals: #normal.
	self
		write: (self transcriptLinesUsingContexts: #(46000 170000))
		asTranscriptOf: aWorkSession.
	aWorkSession workbench monitor tick.
	aScripter pulseUntilReady.
	self assert: aHeader contextLabel text asString equals: '≈85%'.
	self assert: aWorkSession agent contextUsage level equals: #warning.
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchScripterExamples >> headerHidesAReasonThatWouldShowAFragment [
	"The grey reason beside the badge shows only when its words fit whole: in a narrow header, or one where it would be cut to a fragment, it is hidden and the Details line says it instead; in a wide one it shows, and the Details line does not repeat it."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.15 the words of the views, menus and composer are said once and plainly'>
	| aWorkSession aNarrow aCutting aWide |
	aWorkSession := GtLWorkbenchExamples new workSessionWithConversation.
	aNarrow := GtLWorkSessionHeaderElement new workSession: aWorkSession.
	self
		scripterOn: aNarrow
		model: aWorkSession
		extent: 520 @ 220.
	self
		assert: aNarrow stateReasonText
		equals: 'running gt-image: examplesInClassesRun'.
	self assert: aNarrow isStateReasonShown not.
	self
		assert: aNarrow details summaryText
		equals: 'running gt-image: examplesInClassesRun'.
	aCutting := GtLWorkSessionHeaderElement new workSession: aWorkSession.
	self
		scripterOn: aCutting
		model: aWorkSession
		extent: 1300 @ 220.
	self assert: aCutting isStateReasonShown not.
	self
		assert: aCutting details summaryText
		equals: 'running gt-image: examplesInClassesRun'.
	aWide := GtLWorkSessionHeaderElement new workSession: aWorkSession.
	self
		scripterOn: aWide
		model: aWorkSession
		extent: 1800 @ 220.
	self assert: aWide isStateReasonShown.
	self
		assert: aWide details summaryText
		equals: 'Details: image, agent, now, ports, installation, conversation and folders'.
	^ aNarrow
]

{ #category : 'fixtures' }
GtLWorkbenchScripterExamples >> headerIn: aScripter [
	^ (aScripter element query // GtLWorkSessionHeaderElement) anyOne
]

{ #category : 'examples - agent properties' }
GtLWorkbenchScripterExamples >> headerKeepsTheDetailsAndAddsThePropertiesExpander [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.7 the header keeps the Details expander first and shows the agent session''s properties in a second expander, where the Last answer expander was; a work session without a Claude agent has none'>
	| aWorkSession aScripter aHeader aRequest aSessionWithoutAgent |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aScripter := self toolOn: aWorkSession.
	aHeader := self headerIn: aScripter.
	self
		assert: (aHeader children indexOf: aHeader details)
				< (aHeader children indexOf: aHeader agentProperties).
	self
		assert: aHeader agentProperties id asSymbol
		equals: #'header-agent-properties'.
	self assert: aHeader agentProperties isExpanded not.
	self assert: aHeader agentProperties visibility isVisible.
	aRequest := GtLWorkbenchExamples new request.
	aRequest
		useNoAgent;
		title: 'No agent'.
	aSessionWithoutAgent := (aRequest workbench create: aRequest) workSession.
	self assert: aSessionWithoutAgent agentSessionProperties isNil.
	self
		assert: (self headerIn: (self toolOn: aSessionWithoutAgent)) agentProperties visibility
				isVisible not.
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples - agent properties' }
GtLWorkbenchScripterExamples >> headerNamesTheMcpServersAsTheFormAndClaudeDo [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.12 the header names the MCP servers of the run as the New session form and the MCP configuration given to Claude name them, not by the image service that serves them'>
	| aWorkSession aScripter anExpander aRow |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	self
		assert: aWorkSession agent currentRun mcpServers serviceNames asArray
		equals: #('mcp').
	self
		assert: ((aWorkSession mcpConfigurationFileOf: aWorkSession agent currentRun) contents
				includesSubstring: '"gtoolkit"').
	aScripter := self toolOn: aWorkSession.
	anExpander := (self headerIn: aScripter) agentProperties.
	aRow := anExpander sessionProperties readOnlyRows
			detect: [ :each | each label = 'MCP servers' ].
	self assert: aRow value equals: 'gtoolkit'.
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Expand the agent properties';
				id: #'header-agent-properties' ].
	self
		assert: (((anExpander query // #'header-agent-rows') anyOne query // BlTextElement) all
				anySatisfy: [ :each | each text asString = 'gtoolkit' ]).
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples - agent properties' }
GtLWorkbenchScripterExamples >> headerPropertiesRowsOpenTheirObjects [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.7 expanded, the rows of the properties that cannot change in the header open their objects: the Setup row opens the Claude setup as the work session runs it (its resolved Claude folder)'>
	| aWorkSession aScripter |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aScripter := self toolOn: aWorkSession.
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Expand the agent properties';
				id: #'header-agent-properties' ].
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Open the setup';
				id: #'header-agent-row-setupLabel' ].
	aScripter pulseUntilReady.
	self assert: aScripter element pages size equals: 2.
	self
		assert: (aScripter element pages last contentElement query // GtInspector) anyOne
				objectHolder object setup == aWorkSession spec agentKind setup.
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples - agent properties' }
GtLWorkbenchScripterExamples >> headerShowsTheTerminalSessionPropertiesForTheNextRun [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.7 collapsed, the properties expander of Claude in Terminal shows the model, effort, mode, language and setup the run started with, tagged next run: a change applies to the next run'>
	| aWorkSession aScripter anExpander |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aScripter := self toolOn: aWorkSession.
	anExpander := (self headerIn: aScripter) agentProperties.
	self assert: anExpander sessionProperties isLive not.
	self
		assert: (anExpander query // #'header-agent-tag') anyOne text asString
		equals: 'next run'.
	self
		assert: (#(#model #effort #mode #language #setup)
				collect: [ :aKey | (anExpander query // ('header-agent-' , aKey) asSymbol) anyOne text asString ])
		equals: #('default' 'default' 'Auto' 'English' '~/.claude · Bedrock').
	self assert: (anExpander query // #'header-agent-effort-next') all isEmpty.
	self
		assert: (anExpander sessionProperties viewRows collect: [ :each | each label ])
		equals: #('Model' 'Effort' 'Permission mode' 'Language' 'Runs in' 'How Claude Code runs' 'MCP servers' 'Running with').
	self
		assert: (anExpander query // #'header-agent-setup') anyOne boundsInSpace right
				<= anExpander boundsInSpace right.
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchScripterExamples >> helpExplainsThePlanThePreviewShowsAndInspectsIt [
	<gtExample>
	<return: #BlScripter>
	<gtLRequirement: 'agent-workbench/request-4.7 Help in the preview of a menu item opens on the plan the preview shows: what the kind does, where it is allowed, whether it is allowed now, a summary of the plan with what it loses, and its numbered steps; its Inspect plan opens that plan'>
	| aWorkSession aScripter aSubmenu aPlan aHelp aText |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aScripter := self toolOn: aWorkSession.
	aSubmenu := self openLifecycleSubmenuOf: #updateImage in: aScripter.
	aPlan := aSubmenu plan.
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Open Help';
				onSpaceRoot;
				id: #'plan-help' ].
	aScripter pulseUntilReady.
	self assert: aScripter element pages size equals: 2.
	aHelp := GtLImageToolCallExamples new objectOfTheLastPageIn: aScripter.
	self assert: aHelp class equals: GtLOperationHelp.
	self assert: aHelp plan == aPlan.
	self
		assert: ((self tabLabelsOfTheLastPageIn: aScripter) copyFrom: 2 to: 3)
		equals: #('Help' 'Steps').
	aText := aHelp helpText asString.
	self
		assert: (aText
				includesSubstring: (aWorkSession workbench registry kindAt: #updateImage) description).
	self assert: (aText includesSubstring: 'Allowed in').
	self assert: (aText includesSubstring: aPlan planSummaryText asString).
	self openTab: 'Steps' ofTheLastPageIn: aScripter.
	self
		assert: (aScripter element pages last contentElement query // GtLPlanStepsElement)
				anyOne children size
		equals: aPlan steps size.
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Inspect the plan of the help';
				onChildFromBlock: [ :anElement | (anElement pages last contentElement query // #'help-inspect-plan') anyOne ] ].
	aScripter pulseUntilReady.
	self assert: aScripter element pages size equals: 3.
	self
		assert: (GtLImageToolCallExamples new objectOfTheLastPageIn: aScripter) == aPlan.
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'accessing' }
GtLWorkbenchScripterExamples >> idOfProfileNamed: aName in: aWorkbench [
	^ ('profile-'
		, (aWorkbench profiles findFirst: [ :each | each name = aName ]) printString)
		asSymbol
]

{ #category : 'support' }
GtLWorkbenchScripterExamples >> inTheUiProcess: aBlock [
	"aBlock's value, asked as the UI process asks it (BlHostPulseLoopMarker marks the process)."

	| aMarker |
	aMarker := BlHostPulseLoopMarker soleInstance.
	^ [ BlHostPulseLoopMarker markAsUIProcess.
	aBlock value ] ensure: [ aMarker value: nil ]
]

{ #category : 'examples' }
GtLWorkbenchScripterExamples >> inspectPlanOpensTheOperationOnItsDescribedSteps [
	<gtExample>
	<return: #BlScripter>
	<gtLRequirement: 'agent-workbench/request-4.7 Inspect plan in the preview of a menu item opens the plan shown on its Plan view: what the kind does, a summary, and the numbered steps with their intent; the table of its steps is the Plan details view'>
	| aWorkSession aScripter aSubmenu aPlan aPage theTabs |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aScripter := self toolOn: aWorkSession.
	aSubmenu := self openLifecycleSubmenuOf: #updateImage in: aScripter.
	aPlan := aSubmenu plan.
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Inspect plan';
				onSpaceRoot;
				id: #'plan-inspect' ].
	aScripter pulseUntilReady.
	self assert: aScripter element pages size equals: 2.
	self
		assert: (GtLImageToolCallExamples new objectOfTheLastPageIn: aScripter) == aPlan.
	theTabs := self tabLabelsOfTheLastPageIn: aScripter.
	self assert: theTabs second equals: 'Plan'.
	self assert: (theTabs includes: 'Plan details').
	aPage := aScripter element pages last contentElement.
	self
		assert: (aPage query // GtLPlanStepsElement) anyOne children size
		equals: aPlan steps size.
	self
		assert: ((aPage query // BrEditor) all
				anySatisfy: [ :each | 
					each text asString
						= (aWorkSession workbench registry kindAt: #updateImage) description ]).
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'fixtures' }
GtLWorkbenchScripterExamples >> listElementIn: aScripter [
	^ (aScripter element query // GtLWorkbenchListElement) anyOne
]

{ #category : 'examples' }
GtLWorkbenchScripterExamples >> listRowWrapsItsStateToTwoLinesAndShowsAllOfItAsATooltip [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.8 a list row wraps its state to two lines, cuts a longer one with … and gives all of it as a tooltip; the header''s reason gives all of it as a tooltip too'>
	| aWorkSession aScripter aRow aState aHeader |
	aWorkSession := GtLWorkbenchExamples new crashedImageWithLiveAgent.
	aScripter := self
			scripterOn: (GtLWorkbenchListElement new workbench: aWorkSession workbench)
			model: aWorkSession workbench.
	aRow := (aScripter element query // GtLWorkSessionRowElement) anyOne.
	self
		assert: aWorkSession statusBadge reason size > GtLWorkSessionRowElement stateCharacters.
	self assert: (aRow stateText endsWith: '…').
	self
		assert: aRow stateText size
		equals: GtLWorkSessionRowElement stateCharacters.
	aState := (aRow query // #'row-state') anyOne.
	self assert: (aState aptitude isKindOf: BrGlamorousWithExplicitTooltipAptitude).
	self
		assert: aState children first height > (2 * 12)
		description: [ 'the state wraps onto a second line' ].
	self
		assert: (GtLWorkSessionRowElement cutStateText: 'Stopped · the image saved and quit')
		equals: 'Stopped · the image saved and quit'.
	aHeader := GtLWorkSessionHeaderElement new workSession: aWorkSession.
	self
		assert: ((aHeader query // #'header-state-reason') anyOne aptitude children
				anySatisfy: [ :each | each isKindOf: BrGlamorousWithExplicitTooltipAptitude ]).
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'list' }
GtLWorkbenchScripterExamples >> listRowsLeaveTheAnswerToTheChat [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-3.5 a row of the Sessions list shows no answer text, however long the answer: the title, the state, what the agent does now (a running tool or the last promptText) and the details; after a turn that answered its prompt the row shows the prompt, and the work session''s Now still names the answer'>
	| aWorkSession aScripter aRow aWorking anAnswered aTranscript anAnsweredRow |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	GtLWorkbenchExamples new
		writeHookRecord: 'stop'
		of: aWorkSession
		data: {'last_assistant_message'
					-> 'The test depends on the hash order. I sorted the keys first, and the example is green now.'}
				asDictionary.
	aWorkSession workbench monitor tick.
	self assert: (aWorkSession nowText beginsWith: 'answered: The test depends').
	aScripter := self listScripterOn: aWorkSession workbench.
	aRow := (self listElementIn: aScripter) rows first.
	self
		assert: aRow shownLines
		equals: {aWorkSession title.
				aWorkSession statusBadge reason.
				aRow detailsText}.
	self
		assert: (aRow shownLines noneSatisfy: [ :each | each includesSubstring: 'hash order' ]).
	anAnswered := GtLWorkbenchExamples new createdWorkSession.
	aTranscript := anAnswered agentHome / 'transcript.jsonl'.
	aTranscript
		writeStreamDo: [ :aStream | 
			(GtLClaudeTranscriptRecords new twoTurnsTheSecondRunning first: 7)
				do: [ :each | 
					aStream
						nextPutAll: each;
						lf ] ].
	GtLWorkbenchExamples new
		writeHookRecord: 'sessionstart'
		of: anAnswered
		data: (Dictionary new
				at: 'session_id' put: anAnswered agent currentConversation conversationId;
				at: 'transcript_path' put: aTranscript fullName;
				yourself).
	GtLWorkbenchExamples new
		writeHookRecord: 'stop'
		of: anAnswered
		data: {'last_assistant_message'
					-> 'Fixed: the filter now keeps the example frames.'} asDictionary.
	anAnswered workbench monitor tick.
	self assert: (anAnswered nowText beginsWith: 'answered: Fixed: the filter').
	anAnsweredRow := GtLWorkSessionRowElement new workSession: anAnswered.
	self
		assert: (anAnsweredRow shownLines includes: 'prompt: Fix the debugger stack filter').
	self
		assert: (anAnsweredRow shownLines
				noneSatisfy: [ :each | each includesSubstring: 'example frames' ]).
	aWorking := GtLWorkSessionRowElement new
			workSession: GtLWorkbenchExamples new workSessionWithConversation.
	self
		assert: (aWorking shownLines includes: 'running gt-image: examplesInClassesRun').
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'fixtures' }
GtLWorkbenchScripterExamples >> listScripterOn: aWorkbench [
	^ self
		scripterOn: (GtLWorkbenchListElement new workbench: aWorkbench)
		model: aWorkbench
]

{ #category : 'examples' }
GtLWorkbenchScripterExamples >> listShowsWorkSessions [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-14.1 agent-workbench/request-1.6 list: one row per work session with title and state'>
	| aWorkbench aScripter aList |
	aWorkbench := self workbenchWithTwoSessions.
	aScripter := self listScripterOn: aWorkbench.
	aList := self listElementIn: aScripter.
	self assert: aList width equals: GtLWorkbenchListElement listWidth.
	self
		assert: (aList rows collect: [ :each | each titleText ]) asArray
		equals: #('Fix the debugger' 'Review the parser').
	self assert: (aList rows allSatisfy: [ :each | each stateText isEmpty ]).
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'tool' }
GtLWorkbenchScripterExamples >> newSessionDropdownCreatesAndOpensTheWorkSession [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-3.8 New session opens a dropdown with the form; Create opens the new work session in the next pane and closes the dropdown'>
	| aWorkbench aScripter aForm |
	aWorkbench := self workbenchWithTwoSessions.
	aScripter := self
			scripterOn: aWorkbench gtDefaultInspectorTool
			model: aWorkbench.
	self
		assert: (aScripter element query // GtLWorkbenchToolElement) anyOne headerActionIds
		equals: #(#newSession #refresh #'workbench-actions').
	aScripter
		clickStep: [ :s | 
			s
				label: 'New session';
				id: #newSession ].
	aForm := self dropdownFormIn: aScripter.
	self assert: aForm request workbench == aWorkbench.
	aScripter
		clickStep: [ :s | 
			s
				label: 'Focus the title';
				onSpaceRoot;
				id: #title ].
	aScripter
		typeStep: [ :s | 
			s
				label: 'Type the title';
				text: 'From the dropdown' ].
	aScripter pulseUntilReady.
	aScripter
		clickStep: [ :s | 
			s
				label: 'Create';
				onSpaceRoot;
				id: #create ].
	aScripter pulseUntilReady.
	self
		assert: (aWorkbench workSessions collect: [ :each | each title ]) asArray last
		equals: 'From the dropdown'.
	self assert: aScripter element pages size equals: 2.
	self
		assert: (aScripter element query // GtLWorkSessionToolElement) anyOne workSession title
		equals: 'From the dropdown'.
	self
		assert: (aScripter space root query // GtLWorkSessionRequestElement) isEmpty.
	self assert: aWorkbench newSessionDraft ~~ aForm request.
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter

]

{ #category : 'support' }
GtLWorkbenchScripterExamples >> openLifecycleSubmenuOf: aKey in: aScripter [
	"Open the header's Lifecycle dropdown and hover the item of the kind: its submenu shows the plan, or why the kind is refused."

	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Open the Lifecycle dropdown';
				id: #'work-session-lifecycle' ].
	aScripter pulseUntilReady.
	aScripter
		mouseMoveOverStep: [ :aStep | 
			aStep
				label: 'Hover ' , aKey , ' in the Lifecycle dropdown';
				onSpaceRoot;
				id: (#'work-session-action-' , aKey) asSymbol ].
	aScripter pulseUntilReady.
	^ (aScripter space root query // GtLWorkSessionActionPlanElement) anyOne

]

{ #category : 'support' }
GtLWorkbenchScripterExamples >> openSubmenu: anItemId of: aMenuId in: aScripter [
	aScripter
		clickStep: [ :s | 
			s
				label: 'Open the menu ' , aMenuId;
				id: aMenuId ].
	aScripter
		mouseMoveOverStep: [ :s | 
			s
				label: 'Hover ' , anItemId;
				onSpaceRoot;
				id: anItemId ].
	aScripter
		clickStep: [ :s | 
			s
				label: 'Click ' , anItemId;
				onSpaceRoot;
				id: anItemId ].
	aScripter pulseUntilReady
]

{ #category : 'support' }
GtLWorkbenchScripterExamples >> openTab: aLabel ofTheLastPageIn: aScripter [
	aScripter
		clickStep: [ :s | 
			s
				label: 'Open the ' , aLabel , ' tab';
				onChildFromBlock: [ :anElement | 
					(anElement pages last contentElement query // BrTab) all
						detect: [ :each | each label asString = aLabel ] ] ].
	aScripter pulseUntilReady
]

{ #category : 'examples' }
GtLWorkbenchScripterExamples >> operationInspectedBeforeItRunsShowsItsWholePlan [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-14.2 an operation inspected while it waits in the submissions shows its whole plan, since its steps join its plan when it is submitted (its started line journals them), and its view stays open and right while it runs'>
	| aWorkSession aScheduler anOperation aScripter theCountBefore theCountAfter |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aScheduler := GtLSteppedScheduler new.
	aWorkSession system scheduler: aScheduler.
	anOperation := aWorkSession startImage.
	self assert: anOperation steps size equals: 7.
	aScripter := self
			scripterOn: (GtInspectorTool forObject: anOperation)
			model: aWorkSession workbench.
	theCountBefore := (aScripter element query // GtLPlanStepsElement) anyOne
			children size.
	aScheduler runNext.
	aScripter pulseUntilReady.
	self assert: anOperation isDone description: [ anOperation summary ].
	theCountAfter := (aScripter element query // GtLPlanStepsElement) anyOne
			children size.
	self assert: theCountBefore equals: anOperation steps size.
	self assert: theCountAfter equals: anOperation steps size.
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'support' }
GtLWorkbenchScripterExamples >> pin: aDropdownId in: aScripter [
	"Open the dropdown by its button and drag its handle, as a user pins a GT context menu; answer the pinned element."

	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Open the dropdown ' , aDropdownId;
				id: aDropdownId ].
	aScripter pulseUntilReady.
	(aScripter mouseDragBy: 300 @ 40)
		label: 'Drag the handle at the top middle of the dropdown';
		onSpaceRoot;
		// BrMenuSteppedElement;
		// BrPopoverPinnedHandleId;
		play.
	aScripter pulseUntilReady.
	^ ((aScripter space root query // BrPopoverPinnedHandleId) all
		detect: [ :each | each parent parent == aScripter space root ]) parent
]

{ #category : 'examples' }
GtLWorkbenchScripterExamples >> pinnedActionsMenuStaysAndRuns [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.7 the Actions menu pins by the handle at its top middle, in the header and in the inspector; the pinned menu stays while its items run, and what an item opens goes to the next pane'>
	| aWorkSession aScripter aMenu anInspector |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aScripter := self toolOn: aWorkSession.
	aMenu := self pin: #'work-session-actions' in: aScripter.
	self assert: (aScripter space root query // BrMenuSteppedElement) isEmpty.
	self assertHandleAtTheTopMiddleOf: aMenu.
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Inspect the session folder from the pinned menu';
				onSpaceRoot;
				id: #'work-session-session-folder' ].
	aScripter pulseUntilReady.
	self assert: aScripter element pages size equals: 2.
	self
		assert: (aScripter element pages last contentElement query // GtInspector) anyOne
				objectHolder object
		equals: aWorkSession directory.
	self assert: aMenu isAttachedToSceneGraph.
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Refresh configuration from the pinned menu';
				onSpaceRoot;
				id: #'work-session-action-refreshConfiguration' ].
	aScripter pulseUntilReady.
	self assert: aWorkSession operations last kindKey equals: #refreshConfiguration.
	self assert: aWorkSession operations last isDone.
	self assert: aWorkSession operations last requestedBy equals: 'actions menu'.
	self assert: aMenu isAttachedToSceneGraph.
	self assertNoRenderingErrorsIn: aScripter.
	anInspector := self
			scripterOn: (GtInspector forObject: aWorkSession)
			model: aWorkSession.
	self
		assertHandleAtTheTopMiddleOf: (self pin: #'work-session-actions' in: anInspector).
	self assertNoRenderingErrorsIn: anInspector.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchScripterExamples >> pinnedLifecycleMenuRunsItsItems [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.7 the Lifecycle menu pins by the handle at its top middle: the dropdown closes and the menu stays; a direct item runs and its gate is checked on each click, and a plan-first item (Delete) opens its plan with Run in the next pane'>
	| aWorkSession aDirectory aScripter aMenu aPlan |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aDirectory := aWorkSession directory.
	aScripter := self toolOn: aWorkSession.
	aMenu := self pin: #'work-session-lifecycle' in: aScripter.
	self assert: (aScripter space root query // BrMenuSteppedElement) isEmpty.
	self assertHandleAtTheTopMiddleOf: aMenu.
	self assert: (aMenu query // #'work-session-action-delete') isNotEmpty.
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Click Delete in the pinned menu';
				onSpaceRoot;
				id: #'work-session-action-delete' ].
	aScripter pulseUntilReady.
	self assert: aDirectory exists.
	self assert: aScripter element pages size equals: 2.
	aPlan := (aScripter element pages last contentElement query // GtInspector)
			anyOne objectHolder object.
	self assert: aPlan kindKey equals: #delete.
	self assert: aPlan isPlan.
	self
		assert: (aScripter element pages last contentElement query // #'run-plan') isNotEmpty.
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Click Start image in the pinned menu';
				onSpaceRoot;
				id: #'work-session-action-startImage' ].
	aScripter pulseUntilReady.
	self assert: aWorkSession operations last kindKey equals: #startImage.
	self assert: aWorkSession operations last isDone.
	self assert: aWorkSession operations last requestedBy equals: 'lifecycle menu'.
	self assert: aMenu isAttachedToSceneGraph.
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Click Start image again: the pinned item checks its gate';
				onSpaceRoot;
				id: #'work-session-action-startImage' ].
	aScripter pulseUntilReady.
	self assert: aWorkSession operations last isRefused.
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'tool' }
GtLWorkbenchScripterExamples >> pinnedNewSessionFormCreatesAndOffersAFreshDraft [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.7 the New session form pins by the handle at its top middle; Create in the pinned form opens the work session in the next pane and the form stays, on a fresh draft, for the next session'>
	| aWorkbench aScripter aPinned aForm aFreshForm |
	aWorkbench := self workbenchWithTwoSessions.
	aScripter := self
			scripterOn: aWorkbench gtDefaultInspectorTool
			model: aWorkbench.
	aPinned := self pin: #newSession in: aScripter.
	self assert: (aScripter space root query // BrMenuSteppedElement) isEmpty.
	self assertHandleAtTheTopMiddleOf: aPinned.
	aForm := self dropdownFormIn: aScripter.
	self assert: aForm isPinned.
	aScripter
		clickStep: [ :s | 
			s
				label: 'Focus the title';
				onSpaceRoot;
				id: #title ].
	aScripter
		typeStep: [ :s | 
			s
				label: 'Type the title';
				text: 'From the pinned form' ].
	aScripter pulseUntilReady.
	aScripter
		clickStep: [ :s | 
			s
				label: 'Create in the pinned form';
				onSpaceRoot;
				id: #create ].
	aScripter pulseUntilReady.
	self assert: aWorkbench workSessions last title equals: 'From the pinned form'.
	self assert: aScripter element pages size equals: 2.
	self
		assert: (aScripter element query // GtLWorkSessionToolElement) anyOne workSession
		equals: aWorkbench workSessions last.
	self assert: aPinned isAttachedToSceneGraph.
	aFreshForm := self dropdownFormIn: aScripter.
	self assert: aFreshForm ~~ aForm.
	self assert: aFreshForm isPinned.
	self assert: aFreshForm request == aWorkbench newSessionDraft.
	self assert: aFreshForm request ~~ aForm request.
	self assert: (aFreshForm query // #title) anyOne text asString isEmpty.
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchScripterExamples >> previewOfAPlanThatLosesWorkListsItsLossesAndRunsIt [
	<gtExample>
	<return: #BlScripter>
	<gtLRequirement: 'agent-workbench/rule-22 the preview of a plan that loses work says, one line each, what it loses; Run submits that plan, confirmed by its digest'>
	| aWorkSession aScripter aSubmenu aPlan anOperation |
	aWorkSession := GtLWorkbenchLifecycleExamples new
			stoppedWorkSessionWithOwnChanges.
	aScripter := self toolOn: aWorkSession.
	aSubmenu := self openLifecycleSubmenuOf: #delete in: aScripter.
	aPlan := aSubmenu plan.
	self assert: aPlan lossTexts notEmpty.
	self
		assert: ((aSubmenu query // #'plan-summary') anyOne text asString
				endsWith: '; you confirm this plan when you run it').
	self
		assert: ((aSubmenu query // #'plan-loss') all collect: [ :each | each text asString ])
				asArray
		equals: (aPlan lossTexts collect: [ :each | 'Loses ' , each ]) asArray.
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Run the plan shown';
				onSpaceRoot;
				id: #'plan-run' ].
	aScripter pulseUntilReady.
	anOperation := aWorkSession operations last.
	self assert: anOperation == aPlan.
	self assert: anOperation isDone description: [ anOperation summary ].
	self assert: anOperation requestedBy equals: 'lifecycle menu'.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchScripterExamples >> previewOfAnItemSaysWhatItDoesAndSummarisesItsPlan [
	"The submenu of Update image, a kind that shows its plan: its label, its description and a summary of its plan, then its buttons. The steps are not listed there: Help and Inspect plan show them."

	<gtExample>
	<return: #BlScripter>
	<gtLRequirement: 'agent-workbench/request-4.7 agent-workbench/rule-22 the preview of a menu item shows its label, the description of its kind, a summary of its plan (its steps, its commit points, and, for a plan that loses work, that you confirm it when you run it) and the buttons Run, Run and inspect, Inspect plan and Help'>
	| aWorkSession aScripter aSubmenu aPlan theTexts |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aScripter := self toolOn: aWorkSession.
	aSubmenu := self openLifecycleSubmenuOf: #updateImage in: aScripter.
	aPlan := aSubmenu plan.
	self assert: aPlan kindKey equals: #updateImage.
	theTexts := [ :anId | ((aSubmenu query // anId) all collect: [ :each | each text asString ]) asArray ].
	self assert: (theTexts value: #'plan-label') equals: #('Update image').
	self
		assert: (theTexts value: #'plan-description')
		equals: {(aWorkSession workbench registry kindAt: #updateImage) description}.
	self
		assert: (theTexts value: #'plan-summary')
		equals: {aPlan planSummaryText asString}.
	self
		assert: (aPlan planSummaryText asString includesSubstring: 'you confirm') not.
	self assert: (aSubmenu query // GtLPlanStepsElement) isEmpty.
	self assert: (aSubmenu query // #'plan-refusal') isEmpty.
	self
		assert: (#(#'plan-run' #'plan-run-and-inspect' #'plan-inspect' #'plan-help')
				collect: [ :each | (aSubmenu query // each) all size ])
		equals: #(1 1 1 1).
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'form' }
GtLWorkbenchScripterExamples >> previewTextsOf: aForm [
	^ (aForm request preview steps collect: [ :each | each label ]) asArray
]

{ #category : 'form' }
GtLWorkbenchScripterExamples >> profileFillsTheSettingsTheUserCanChange [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-3.8 choosing a profile fills the form with its settings; the user changes them (image, GT window, agent); choosing a profile again refills them'>
	| aWorkbench aScripter aForm aReleaseId aWorkerId |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	(aWorkbench layout root fileSystem / 'images' / 'gt-dev'
		/ 'GlamorousToolkit.image') ensureCreateFile.
	aReleaseId := ('profile-'
			, (aWorkbench profiles findFirst: [ :each | each name = 'GT release + Claude' ])
					printString) asSymbol.
	aWorkerId := ('profile-'
			, (aWorkbench profiles
					findFirst: [ :each | each name = 'Worker image (no agent)' ]) printString)
			asSymbol.
	aScripter := self
			scripterOn: (GtInspectorTool forObject: aWorkbench newRequest)
			model: aWorkbench.
	aForm := self formIn: aScripter.
	self assert: aForm imageField imageChoice equals: #profile.
	self assert: aForm agentChoice equals: #terminal.
	aScripter
		clickStep: [ :s | 
			s
				label: 'Choose the GT release profile';
				id: aReleaseId ].
	self assert: aForm imageField imageChoice equals: #release.
	self
		assert: aForm imageField imageText
		equals: aWorkbench system latestGtRelease tag.
	self assert: aForm imageField windowChoice equals: #gtWindow.
	self assert: aForm agentChoice equals: #terminal.
	aScripter
		clickStep: [ :s | 
			s
				label: 'Run it headless';
				id: #headless ].
	self assert: aForm request spec vmMode equals: #headless.
	aScripter
		clickStep: [ :s | 
			s
				label: 'Use an existing installation';
				id: #existingInstallation ].
	self assert: aForm imageField isImageFieldVisible.
	self
		assert: (aForm problemTexts
				anySatisfy: [ :each | each includesSubstring: 'choose the existing installation' ]).
	self assert: aForm isCreateEnabled not.
	aScripter
		clickStep: [ :s | 
			s
				label: 'Focus the installation folder';
				id: #imageValue ].
	aScripter
		typeStep: [ :s | 
			s
				label: 'Type the folder';
				text: '/images/gt-dev' ].
	aScripter pulseUntilReady.
	self
		assert: aForm request spec imageSource label
		equals: 'existing installation /images/gt-dev'.
	self assert: aForm problemTexts isEmpty.
	aScripter
		clickStep: [ :s | 
			s
				label: 'No agent';
				id: #'agent-kind-noAgent' ].
	self assert: aForm isAgentPaneVisible not.
	self assert: aForm request spec agentKind isNil.
	self
		assert: ((self previewTextsOf: aForm) includes: 'Prepare agent folder') not.
	aScripter
		clickStep: [ :s | 
			s
				label: 'Choose the worker profile';
				id: aWorkerId ].
	aScripter
		clickStep: [ :s | 
			s
				label: 'Choose the GT release profile again';
				id: aReleaseId ].
	self assert: aForm imageField imageChoice equals: #release.
	self assert: aForm imageField windowChoice equals: #gtWindow.
	self assert: aForm agentChoice equals: #terminal.
	self assert: aForm isAgentPaneVisible.
	self assert: aForm request spec vmMode equals: #interactive.
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'form' }
GtLWorkbenchScripterExamples >> profileToggleShowsTheSelectedProfile [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-3.8 the request form shows which profile is selected; choosing another one changes the description and the preview'>
	| aWorkbench aScripter aForm theDefaultSteps |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aScripter := self
			scripterOn: (GtInspectorTool forObject: aWorkbench newRequest)
			model: aWorkbench.
	aForm := self formIn: aScripter.
	self
		assert: aForm activatedProfileName
		equals: aWorkbench quickStartProfile name.
	theDefaultSteps := self previewTextsOf: aForm.
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Choose the worker profile';
				id: (self idOfProfileNamed: 'Worker image (no agent)' in: aWorkbench) ].
	self assert: aForm activatedProfileName equals: 'Worker image (no agent)'.
	self assert: aForm request profile name equals: 'Worker image (no agent)'.
	self assert: (self previewTextsOf: aForm) ~= theDefaultSteps.
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'tool' }
GtLWorkbenchScripterExamples >> progressShowsStepsAndCancelWorks [
	"The probe is read before it tells the status (GtLWorkbenchMonitor>>#probe:), so the header shows the cancelled creation after a later pulse: the example waits for it, pulsing."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-14.2 agent-workbench/client-3.8 progress shows the steps, the header buttons are hidden while busy, Cancel stops the operation'>
	<gtLRequirement: 'agent-workbench/request-15.7 a cancelled creation is Incomplete, not Failed, and the header says at which step it was cancelled'>
	| aWorkbench aProcessService aPoller anOperation aScripter aHeader aProgress |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aProcessService := aWorkbench system host processes.
	aProcessService longBehavior: #hangs.
	aPoller := GtLConditionPoller new
			pollInterval: 20 milliSeconds;
			yourself.
	aWorkbench system
		scheduler: GtLForkingScheduler new;
		poller: aPoller.
	anOperation := aWorkbench
			create: ((GtLWorkSessionRequest
					workbench: aWorkbench
					profile: GtLWorkbenchProfile releaseWithClaude)
					title: 'Cancel me';
					yourself).
	[ self
		assert: (aPoller
				waitUntil: [ (aProcessService processesOfKind: #long) notEmpty ]
				timeout: 3 seconds).
	aScripter := self toolOn: anOperation workSession.
	aHeader := self headerIn: aScripter.
	self assert: (aHeader stateText beginsWith: 'Busy · Create: ').
	self assert: aHeader toolbarIds isEmpty.
	aProgress := (aHeader query // GtLOperationProgressElement) anyOne.
	self assert: aProgress operation == anOperation.
	self assert: (aProgress query // BrProgress) all notEmpty.
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Cancel the create';
				id: #cancel ] ] ensure: [ anOperation workSession cancel ].
	self assert: (aPoller waitUntil: [ anOperation isEnded ] timeout: 3 seconds).
	self
		assert: (aPoller
				waitUntil: [ anOperation workSession status probe notNil ]
				timeout: 3 seconds).
	aScripter pulseUntilReady.
	self assert: anOperation isCancelled.
	self assert: (aProcessService processesOfKind: #long) isEmpty.
	self assert: aProgress operation isNil.
	self assert: aHeader toolbarIds notEmpty.
	self assert: anOperation workSession statusBadge key equals: #incomplete.
	self
		assert: (anOperation workSession status reason beginsWith: 'creation cancelled at ')
		description: [ anOperation workSession status reason ].
	self
		assert: (aPoller
				waitUntil: [ aScripter pulse.
					aHeader stateReasonText = anOperation workSession status reason ]
				timeout: 3 seconds)
		description: [ aHeader stateReasonText ].
	^ aScripter
]

{ #category : 'support' }
GtLWorkbenchScripterExamples >> pulse: aScripter until: aBlock [
	"The Spotter searches in background processes: pulse until aBlock holds, for at most two seconds."

	| aDeadline |
	aDeadline := DateAndTime now + 2 seconds.
	[ aScripter pulseUntilReady.
	aBlock value or: [ DateAndTime now > aDeadline ] ]
		whileFalse: [ (Delay forMilliseconds: 20) wait ].
	^ aBlock value
]

{ #category : 'examples - settings' }
GtLWorkbenchScripterExamples >> quitPolicyCheckboxesShowThatAChangeAppliesThenItsOutcome [
	"A checkbox of the Quit policy view changes its setting through an operation of the workbench and never waits: while the change has not run (its scheduler holds it), the box shows that it applies, and a second click, which the runner refuses since the first change holds the workbench, shows why and goes back to the setting's value. Once the first change ended, its box shows the new value and no reason."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-11.4 the Quit policy checkboxes never wait in the UI process: each shows that its change applies, then its outcome; a refused change shows its reason'>
	| aWorkbench aScripter aScheduler aStepped aFirst aSecond |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aScheduler := aWorkbench system scheduler.
	aStepped := GtLSteppedScheduler new.
	aScripter := self
			scripterOn: aWorkbench gtDefaultInspectorTool
			model: aWorkbench
			extent: 1600 @ 1200.
	self openTab: 'Quit policy' ofTheLastPageIn: aScripter.
	aWorkbench system scheduler: aStepped.
	[ self click: #stopAllAtNextQuit in: aScripter.
	aFirst := (aScripter element query // #'refusal-stopAllAtNextQuit') anyOne.
	self assert: aFirst text asString equals: 'applying…'.
	self assert: aStepped pending size equals: 1.
	self assert: aWorkbench settings stopAllAtNextQuit not.
	self click: #stopWorkSessionsOnQuit in: aScripter.
	aScripter pulseUntilReady.
	aSecond := (aScripter element query // #'refusal-stopWorkSessionsOnQuit')
			anyOne.
	self
		assert: (aSecond text asString beginsWith: 'busy with Change')
		description: [ aSecond text asString ].
	self
		assert: (aScripter element query // #stopWorkSessionsOnQuit) anyOne isChecked
		equals: aWorkbench settings stopWorkSessionsOnQuit.
	aStepped runNext ] ensure: [ aWorkbench system scheduler: aScheduler ].
	aScripter pulseUntilReady.
	self assert: aWorkbench settings stopAllAtNextQuit.
	self assert: (aScripter element query // #stopAllAtNextQuit) anyOne isChecked.
	self assert: aFirst text asString isEmpty.
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchScripterExamples >> quitPolicyToggleWritesSettings [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-11.4 agent-workbench/client-11.2 settings view with a toggle per setting; the one-shot override is set from the view and persisted'>
	| aWorkbench anElement aScripter |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	(aWorkbench gtQuitPolicyFor: GtPhlowEmptyView new)
		asElementDo: [ :each | anElement := each ].
	aScripter := self scripterOn: anElement model: aWorkbench.
	aScripter
		clickStep: [ :s | 
			s
				label: 'Check: stop work sessions at the next quit only';
				id: #stopAllAtNextQuit ].
	aScripter
		assertStep: [ :s | 
			s
				label: 'The one-shot override is on and in settings.json';
				value: [ :aRoot | 
						{aWorkbench settings stopAllAtNextQuit.
							(GtLCanonicalJson readFile: aWorkbench layout settingsFile)
								at: 'stopAllAtNextQuit'.
							aWorkbench settings stopWorkSessionsOnQuit} ]
					equals: [ {true.
							true.
							false} ] ].
	aScripter
		clickStep: [ :s | 
			s
				label: 'Uncheck it again';
				id: #stopAllAtNextQuit ].
	aScripter
		assertStep: [ :s | 
			s
				label: 'The override is off again';
				value: [ :aRoot | 
						(GtLCanonicalJson readFile: aWorkbench layout settingsFile)
							at: 'stopAllAtNextQuit' ]
					equals: [ false ] ].
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples - chat' }
GtLWorkbenchScripterExamples >> readyTranscriptLines [
	^ {'{"type":"user","timestamp":"' , (GtLFakeClock utcStampAt: 0)
			, '","message":{"role":"user","content":"Reply with the word READY and nothing else."}}'.
		'{"type":"assistant","timestamp":"' , (GtLFakeClock utcStampAt: 5)
			, '","message":{"id":"m1","model":"claude-opus-5-5","content":[{"type":"text","text":"READY"}],"usage":{"input_tokens":10,"output_tokens":5,"cache_creation_input_tokens":0,"cache_read_input_tokens":1000}}}'}
]

{ #category : 'examples - agent properties' }
GtLWorkbenchScripterExamples >> refusedPropertyChangeShowsItsReason [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.7 a property change in the header that the work session refuses (here: another workbench image holds the lease) shows the reason under the form, and the settings stay'>
	| aWorkSession aScripter anExpander aFailure |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aScripter := self toolOn: aWorkSession.
	anExpander := (self headerIn: aScripter) agentProperties.
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Expand the agent properties';
				id: #'header-agent-properties' ].
	aWorkSession workbench lease beHeldByAnother.
	self
		accept: 'high'
		for: 'effort'
		in: anExpander.
	aScripter pulseUntilReady.
	aFailure := (anExpander query // #'header-agent-failure') anyOne.
	self assert: aFailure visibility isVisible.
	self
		assert: aFailure text asString
		equals: aWorkSession workbench lease readOnlyReason.
	self assert: aWorkSession spec agentKind settings effort isNil.
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'form' }
GtLWorkbenchScripterExamples >> requestFormTypedIntoValidatesAndCreates [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-3.8 agent-workbench/request-6.12 the request form is typed into, validates on every change and creates; the port of an image MCP server is edited in its row of the MCP servers section'>
	| aWorkbench aScripter aForm |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkbench system host processes holdPortByForeignProcess: 8301.
	aWorkbench monitor probeAllInBackground.
	aScripter := self
			tallScripterOn: (GtInspectorTool forObject: aWorkbench newRequest)
			model: aWorkbench.
	aForm := self formIn: aScripter.
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Choose the worker profile';
				id: (self idOfProfileNamed: 'Worker image (no agent)' in: aWorkbench) ].
	self assert: aForm request profile name equals: 'Worker image (no agent)'.
	self
		assert: ((self previewTextsOf: aForm) includes: 'Prepare agent folder') not.
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Choose the fake Claude profile';
				id: #'profile-1' ].
	self assert: ((self previewTextsOf: aForm) includes: 'Prepare agent folder').
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Focus the title';
				id: #title ].
	aScripter
		typeStep: [ :aStep | 
			aStep
				label: 'Type the title';
				text: 'Form session' ].
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Focus the port of the image''s MCP server in its row';
				id: #'mcp-port-mcp' ].
	aScripter
		typeStep: [ :aStep | 
			aStep
				label: 'Type a taken port';
				text: '8301' ].
	aScripter pulseUntilReady.
	self assert: aForm request title equals: 'Form session'.
	self
		assert: aForm problemTexts
		equals: #('Ports: port 8301 for mcp is taken by another process').
	self assert: aForm isCreateEnabled not.
	4
		timesRepeat: [ aScripter
				keyPressStep: [ :aStep | 
					aStep
						label: 'Erase the port';
						key: BlKeyboardKey backspace ] ].
	aScripter pulseUntilReady.
	self assert: aForm problemTexts isEmpty.
	self assert: aForm isCreateEnabled.
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Create';
				id: #create ].
	aScripter pulseUntilReady.
	self
		assert: (aWorkbench workSessions collect: [ :each | each title ]) asArray
		equals: #('Form session').
	self assert: aScripter element pages size equals: 2.
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples - restore' }
GtLWorkbenchScripterExamples >> restoreListsEveryConversationAndCopiesItsResumeLine [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-6.5 the Restore view of the Workbench tool lists every conversation of every work session, About is the agent''s title else the user''s title, a button copies the resume line, and the view follows new conversations'>
	| aWorkSession aWorkbench aSecond aScripter theEntries |
	aWorkSession := GtLWorkbenchExamples new workSessionWithConversation.
	aWorkbench := aWorkSession workbench.
	aSecond := (aWorkbench
			create: ((GtLWorkbenchExamples new requestIn: aWorkbench)
					title: 'Parser';
					yourself)) workSession.
	self
		write: {'{"type":"summary","aiTitle":"Fix the parser''s error recovery"}'}
		asTranscriptOf: aSecond.
	aWorkbench monitor tick.
	aScripter := self
			scripterOn: aWorkbench gtDefaultInspectorTool
			model: aWorkbench.
	self openTab: 'Resume lines' ofTheLastPageIn: aScripter.
	theEntries := aWorkbench restoreEntries.
	self
		assert: (theEntries collect: [ :each | each about ]) asArray
		equals: #('Fix the debugger' 'Fix the parser''s error recovery').
	self click: #'copy-resume-2' in: aScripter.
	self
		assert: Clipboard clipboardText asString
		equals: theEntries second resumeLine.
	self
		assert: (theEntries second resumeLine
				includesSubstring: aSecond agent currentConversation conversationId).
	aWorkSession stopAgent.
	aWorkSession launch: (GtLAgentLaunch newConversationWith: 'Run the examples').
	aScripter pulseUntilReady.
	self assert: aWorkbench restoreEntries size equals: 3.
	aScripter
		assertStep: [ :s | 
			s
				label: 'The new conversation has its row';
				exists;
				id: #'copy-resume-3' ].
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchScripterExamples >> rowSaysTheRunningToolOnce [
	"A list row says what the agent does now only when its state line does not say it already: the running tool is said once, as in the header."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.15 the words of the views, menus and composer are said once and plainly'>
	| aRow |
	aRow := GtLWorkSessionRowElement new
			workSession: GtLWorkbenchExamples new workSessionWithConversation.
	self
		assert: (aRow shownLines
				count: [ :each | each = 'running gt-image: examplesInClassesRun' ])
		equals: 1.
	^ aRow
]

{ #category : 'examples' }
GtLWorkbenchScripterExamples >> runningOperationOpensFromTheHeader [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.8 a running operation is inspectable from the header: its summary row and its inspect button open it while it runs'>
	| aWorkbench aProcessService aPoller anOperation aScripter aHeader |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aProcessService := aWorkbench system host processes.
	aProcessService longBehavior: #hangs.
	aPoller := GtLConditionPoller new
			pollInterval: 20 milliSeconds;
			yourself.
	aWorkbench system
		scheduler: GtLForkingScheduler new;
		poller: aPoller.
	anOperation := aWorkbench
			create: ((GtLWorkSessionRequest
					workbench: aWorkbench
					profile: GtLWorkbenchProfile releaseWithClaude)
					title: 'Inspect me';
					yourself).
	[ self
		assert: (aPoller
				waitUntil: [ (aProcessService processesOfKind: #long) notEmpty ]
				timeout: 3 seconds).
	aScripter := self toolOn: anOperation workSession.
	aHeader := self headerIn: aScripter.
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Open the running operation from its summary';
				id: #'progress-operation' ].
	aScripter pulseUntilReady.
	self assert: aScripter element pages size equals: 2.
	self
		assert: (aScripter element pages last contentElement query // GtInspector) anyOne
				objectHolder object == anOperation.
	self assert: anOperation isEnded not.
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Open it again with the inspect button';
				id: #'progress-inspect' ].
	aScripter pulseUntilReady.
	self assert: aScripter element pages size equals: 2.
	self
		assert: (aScripter element pages last contentElement query // GtInspector) anyOne
				objectHolder object == anOperation ]
		ensure: [ anOperation workSession cancel ].
	self assert: (aPoller waitUntil: [ anOperation isEnded ] timeout: 3 seconds).
	^ aScripter
]

{ #category : 'fixtures' }
GtLWorkbenchScripterExamples >> scripterOn: anElement model: aModel [
	^ self
		scripterOn: anElement
		model: aModel
		extent: 1600 @ 1800
]

{ #category : 'fixtures' }
GtLWorkbenchScripterExamples >> scripterOn: anElement model: aModel extent: aPoint [
	| aScripter |
	aScripter := BlScripter new
			extent: aPoint;
			model: aModel;
			element: (GtPager createWrappedOn: anElement);
			yourself.
	aScripter pulseUntilReady.
	^ aScripter
]

{ #category : 'support' }
GtLWorkbenchScripterExamples >> search: aString inSpotterOf: aScripter until: aBlock [
	"Types aString into the open Spotter, whose search has the focus, and waits until its rows satisfy aBlock."

	aScripter
		typeStep: [ :s | 
			s
				label: 'Search ' , aString;
				text: aString ].
	^ self
		pulse: aScripter
		until: [ aBlock value: (self spotterRowsIn: aScripter) ]
]

{ #category : 'fixtures' }
GtLWorkbenchScripterExamples >> selectTab: aTitle in: aScripter [
	aScripter
		doStep: [ :aStep | 
			aStep
				label: 'Open the ' , aTitle , ' view';
				action: [ :aTab | aTab viewModel select ];
				// BrTab;
				@ [ :each | each label asString = aTitle ] ].
	aScripter pulseUntilReady
]

{ #category : 'list' }
GtLWorkbenchScripterExamples >> selectingOpensWorkSessionTool [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-3.5 selection spawns the work session tool into the next pane'>
	| aScripter aList aTool |
	aScripter := self listShowsWorkSessions.
	aList := self listElementIn: aScripter.
	aScripter
		doStep: [ :aStep | 
			aStep
				label: 'Select the first row (under the Uncategorised header)';
				block: [ aList list selectOne: 2 ] ].
	aScripter pulseUntilReady.
	self assert: aScripter element pages size equals: 2.
	aTool := (aScripter element query // GtLWorkSessionToolElement) anyOne.
	self assert: aTool workSession == aList workbench workSessions first.
	self
		assert: aTool header background paint color
		equals: aTool workSession appearance tint.
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples - settings' }
GtLWorkbenchScripterExamples >> settingsAreEditedInTheWorkbenchToolAndPersisted [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-11.4 agent-workbench/client-14.4 the Settings view of the Workbench tool edits every setting; a sub-second duration survives settings.json; a malformed value is refused with its reason'>
	| aWorkbench aScripter |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aScripter := self
			scripterOn: aWorkbench gtDefaultInspectorTool
			model: aWorkbench
			extent: 1600 @ 4200.
	self openTab: 'Settings' ofTheLastPageIn: aScripter.
	self
		assert: (aScripter element query // GtLSettingEditorElement) all size
		equals: GtLWorkbenchSettings all size.
	self
		type: '0.25'
		into: #'setting-channelTimeout'
		in: aScripter.
	self click: #'set-channelTimeout' in: aScripter.
	self assert: aWorkbench settings channelTimeout equals: 250 milliSeconds.
	self assert: aWorkbench readSettings channelTimeout equals: 250 milliSeconds.
	self
		type: 'soon'
		into: #'setting-probeTimeout'
		in: aScripter.
	self click: #'set-probeTimeout' in: aScripter.
	self
		assert: (aScripter element query // #'refusal-probeTimeout') anyOne text asString
		equals: 'Probe timeout (s): a duration is a positive number of seconds, such as 0.3 or 20'.
	self
		assert: aWorkbench readSettings probeTimeout
		equals: aWorkbench settings probeTimeout.
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples - settings' }
GtLWorkbenchScripterExamples >> settingsSetShowsThatItAppliesThenItsOutcomeWithoutWaiting [
	"Set in the Settings view submits the change of the setting, an operation of the workbench, and returns at once: while the operation has not run (here its scheduler holds it), the editor shows that it applies, and a second change, which the runner refuses since the first holds the workbench, shows its reason at once. Once the first ended, its whenEnded: block shows its outcome back in the UI process."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-11.4 Set in the Settings view never waits in the UI process: it shows that the change applies, then its outcome; a refused change shows its reason'>
	| aWorkbench aScripter aScheduler aStepped anApplying aRefused |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aScheduler := aWorkbench system scheduler.
	aStepped := GtLSteppedScheduler new.
	aScripter := self
			scripterOn: aWorkbench gtDefaultInspectorTool
			model: aWorkbench
			extent: 1600 @ 3400.
	self openTab: 'Settings' ofTheLastPageIn: aScripter.
	aWorkbench system scheduler: aStepped.
	[ self
		type: '0.25'
		into: #'setting-channelTimeout'
		in: aScripter.
	self click: #'set-channelTimeout' in: aScripter.
	anApplying := (aScripter element query // #'refusal-channelTimeout') anyOne.
	self assert: anApplying text asString equals: 'applying…'.
	self assert: aStepped pending size equals: 1.
	self assert: aWorkbench settings channelTimeout ~= 250 milliSeconds.
	self
		type: '7'
		into: #'setting-probeTimeout'
		in: aScripter.
	self click: #'set-probeTimeout' in: aScripter.
	aRefused := (aScripter element query // #'refusal-probeTimeout') anyOne.
	self
		assert: (aRefused text asString beginsWith: 'busy with Change Control channel timeout')
		description: [ aRefused text asString ].
	self assert: aStepped pending size equals: 1.
	aStepped runNext ] ensure: [ aWorkbench system scheduler: aScheduler ].
	aScripter pulseUntilReady.
	self assert: aWorkbench settings channelTimeout equals: 250 milliSeconds.
	self assert: anApplying text asString isEmpty.
	self assert: anApplying visibility equals: BlVisibility gone.
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchScripterExamples >> shutdownFromTheToolbarStopsTheAgentAndTheImage [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-4 Shut down is reachable from the work session tool, gated by the registry: it stops the agent and the image'>
	| aWorkSession aScripter aProcessService |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aProcessService := aWorkSession system host processes.
	aScripter := self toolOn: aWorkSession.
	self clickLifecycleAction: #shutdown in: aScripter.
	self assert: aWorkSession status state equals: GtLWorkSessionState stopped.
	self assert: (aProcessService processesOfKind: #image) isEmpty.
	self assert: (aProcessService processesOfKind: #agent) isEmpty.
	self assert: ((self headerIn: aScripter) lifecycleIds includes: #shutdown) not.
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'support' }
GtLWorkbenchScripterExamples >> spotterIn: aScripter [
	"The Spotter a dropdown of aScripter's space shows, or nil."

	^ (aScripter space root query // GtStreamingSpotterElement) all
		ifEmpty: [ nil ]
		ifNotEmpty: [ :theSpotters | theSpotters first ]
]

{ #category : 'support' }
GtLWorkbenchScripterExamples >> spotterRowsIn: aScripter [
	"The rows the open Spotter of aScripter shows, as text; it searches in the background, so the rows come when it pulses."

	^ ((aScripter space root query // GtSpotterCandidateElementId) all
		collect: [ :aCandidate | 
			((aCandidate query // BrLabel) all collect: [ :each | each text asString ])
				first ]) asArray
]

{ #category : 'Start card' }
GtLWorkbenchScripterExamples >> startCardFollowsAStoppedSession [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.13 the Start card follows a state change of a work session it shows, which the workbench announces only as a change of that session: the row''s state and the counts by status, in the badges'' words, change'>
	| aWorkbench aScripter aCard aParser |
	aWorkbench := self workbenchWithThreeSessionsOfThreeMinutes.
	aScripter := self
			scripterOn: (GtLStartCardElement new workbench: aWorkbench)
			model: aWorkbench.
	aCard := (aScripter element query // GtLStartCardElement) anyOne.
	aParser := aWorkbench workSessions second.
	self assert: aCard countsText equals: '3 · 2 Working · 1 Stopped'.
	self assert: aParser stopAgent isDone.
	self assert: aParser stopImage isDone.
	aScripter pulseUntilReady.
	self assert: aCard countsText equals: '3 · 2 Stopped · 1 Working'.
	self
		assert: (aCard rows detect: [ :each | each workSession == aParser ]) stateText
		equals: 'installation present, no image process'.
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchScripterExamples >> startCardFollowsTheWorkbenchActivatedAtImageStart [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-11.1 agent-workbench/rule-13 agent-workbench/request-9.13 a Start card saved in a world holds the workbench of an earlier image start; when the image start activates a workbench, the card rebinds to it: its counts, its rows, its one New session button and its Workbench button use the activated workbench'>
	| aSavedWorkbench anActivatedWorkbench anAnnouncer aScripter aCard |
	aSavedWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	anActivatedWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	anActivatedWorkbench
		create: (GtLWorkbenchExamples new requestIn: anActivatedWorkbench).
	anAnnouncer := Announcer new.
	aScripter := self
			scripterOn: (GtLStartCardElement new
					listenToActivationsOf: anAnnouncer;
					workbench: aSavedWorkbench)
			model: aSavedWorkbench.
	aCard := (aScripter element query // GtLStartCardElement) anyOne.
	self assert: aCard countsText isEmpty.
	self assert: aCard rows isEmpty.
	anAnnouncer announce: (GtLWorkbenchActivated workbench: anActivatedWorkbench).
	aScripter pulseUntilReady.
	self assert: aCard workbench == anActivatedWorkbench.
	self assert: aCard countsText equals: '1 · 1 Working'.
	self
		assert: aCard rowTitles
		equals: (anActivatedWorkbench workSessions collect: [ :each | each title ]) asArray.
	self assert: (aScripter element query // #newSession) all size equals: 1.
	self click: #openWorkbench in: aScripter.
	self
		assert: (aScripter element query // GtLWorkbenchToolElement) anyOne workbench
				== anActivatedWorkbench.
	self click: #newSession in: aScripter.
	self
		assert: (self dropdownFormIn: aScripter) request workbench == anActivatedWorkbench.
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'Start card' }
GtLWorkbenchScripterExamples >> startCardIgnoresAChangeOfTheCategories [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.13 agent-workbench/request-4.12 the Start card shows no categories: a fold or another change of the categories does not rebuild its rows, a Create does'>
	| aWorkbench aScripter aCard theItems |
	aWorkbench := self workbenchWithThreeSessionsOfThreeMinutes.
	aScripter := self
			scripterOn: (GtLStartCardElement new workbench: aWorkbench)
			model: aWorkbench.
	aCard := (aScripter element query // GtLStartCardElement) anyOne.
	theItems := aCard sessionsList items.
	self assert: (aWorkbench addCategory: 'Parser') isNil.
	self assert: (aWorkbench toggleCategory: 'Parser') isNil.
	aScripter pulseUntilReady.
	self assert: aCard sessionsList items == theItems.
	aWorkbench
		create: ((GtLWorkbenchExamples new requestIn: aWorkbench)
				title: 'Newest';
				yourself).
	aScripter pulseUntilReady.
	self assert: aCard rowTitles first equals: 'Newest'.
	^ aScripter
]

{ #category : 'Start card' }
GtLWorkbenchScripterExamples >> startCardListsTheWorkSessionsNewestFirst [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.13 the Start card lists the work sessions newest first, each a compact row with its colour bar, title and state (what the agent does now and the details stay in the workbench''s list), under one header line with the counts by state; a session created later appears at the top; the order is by creation time, also after a workbench image restart scans the folders in alphabetical order'>
	| aWorkbench aScripter aCard aCounts aFourth aRescanned |
	aWorkbench := self workbenchWithThreeSessionsOfThreeMinutes.
	aScripter := self
			scripterOn: (GtLStartCardElement new workbench: aWorkbench)
			model: aWorkbench.
	aCard := (aScripter element query // GtLStartCardElement) anyOne.
	self
		assert: aCard rowTitles
		equals: #('Epicea log growth' 'Review the parser' 'Fix the debugger').
	aCard rows
		do: [ :aRow | 
			self assert: aRow bar barColor equals: aRow workSession appearance marker.
			self
				assert: aRow shownLines
				equals: (aRow workSession statusBadge reason
						ifEmpty: [ {aRow workSession title} ]
						ifNotEmpty: [ :aReason | 
							{aRow workSession title.
								aReason} ]) ].
	aCounts := (aCard query // #'start-card-counts') anyOne.
	self assert: aCounts text asString equals: '3 · 2 Working · 1 Stopped'.
	self
		assert: (aCounts parent children collect: [ :each | each text asString ]) asArray
		equals: #('Work sessions' '3 · 2 Working · 1 Stopped').
	self assert: aCard shownNoteText isEmpty.
	aFourth := (aWorkbench
			create: ((GtLWorkbenchExamples new requestIn: aWorkbench)
					title: 'Newest';
					yourself)) workSession.
	aScripter pulseUntilReady.
	self assert: aCard rowTitles first equals: aFourth title.
	self assert: aCard countsText equals: '4 · 3 Working · 1 Stopped'.
	aRescanned := GtLWorkbenchExamples new secondWorkbenchImageOn: aWorkbench.
	aRescanned catalog scan.
	self
		assert: (aRescanned workSessions collect: [ :each | each name ]) asArray
		equals: {aFourth name.
				'x-epicea'.
				'y-parser'.
				'z-debugger'}.
	self
		assert: ((GtLStartCardElement new workbench: aRescanned) shownWorkSessions
				collect: [ :each | each title ])
		equals: #('Newest' 'Epicea log growth' 'Review the parser' 'Fix the debugger').
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'Start card' }
GtLWorkbenchScripterExamples >> startCardOfAReadOnlyWorkbenchImageShowsWhyAndDisablesNewSession [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.13 agent-workbench/rule-3 the Start card of a workbench image that does not hold the lease, which lists no work sessions since it was not activated, shows the lease reason and that it does not list them instead of a count, and disables New session, as the Workbench tool does'>
	| aFirst aSecond aScripter aCard |
	aFirst := self workbenchWithThreeSessionsOfThreeMinutes.
	self assert: aFirst lease acquire.
	aSecond := GtLWorkbenchExamples new secondWorkbenchImageOn: aFirst.
	aSecond activate.
	aSecond monitor stop.
	self assert: aSecond workSessions isEmpty.
	aScripter := self
			scripterOn: (GtLStartCardElement new workbench: aSecond)
			model: aSecond.
	aCard := (aScripter element query // GtLStartCardElement) anyOne.
	self
		assert: aCard shownNoteText
		equals: aSecond readOnlyRefusal , '; this image does not list them'.
	self
		assert: (aCard shownNoteText
				includesSubstring: 'another GT image manages these work sessions').
	self assert: aCard countsText isEmpty.
	self assert: aCard rows isEmpty.
	self assert: (aCard query // #newSession) anyOne isEnabled not.
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'Start card' }
GtLWorkbenchScripterExamples >> startCardOfAnAgentImageSaysSoAndOffersNothing [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.13 agent-workbench/client-11.1 in an agent image, which activates no workbench, the Start card only says that the workbench image manages its work sessions: no rows, no New session, no Workbench'>
	| aScripter aCard |
	aScripter := self
			scripterOn: (GtLStartCardElement newInHomeFor: nil)
			model: nil.
	aCard := (aScripter element query // GtLStartCardElement) anyOne.
	self
		assert: aCard shownNoteText
		equals: 'This is an agent image: its work sessions are managed by the workbench image'.
	self assert: aCard rows isEmpty.
	self assert: (aCard query // #newSession) isEmpty.
	self assert: (aCard query // #openWorkbench) isEmpty.
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'Start card' }
GtLWorkbenchScripterExamples >> startCardOpensToolsInTabs [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.13 the Start card opens what it shows in tabs, as on the GT home where no pager takes a spawn: Workbench opens the workbench, a click on a session row opens that session and leaves no selection, so a second click opens it again, and New session opens the form in a dropdown whose Create opens the new session and adds its row'>
	| aWorkbench aWorld aScripter aCard aSpaces |
	aWorkbench := self workbenchWithThreeSessionsOfThreeMinutes.
	aCard := GtLStartCardElement newInHomeFor: aWorkbench.
	aWorld := GtLShownSpacesElement new
			constraintsDo: [ :c | 
				c horizontal matchParent.
				c vertical matchParent ];
			addChild: aCard;
			yourself.
	aScripter := BlScripter new
			extent: 1200 @ 900;
			model: aWorkbench;
			element: aWorld;
			yourself.
	aScripter pulseUntilReady.
	self click: #openWorkbench in: aScripter.
	2
		timesRepeat: [ aScripter
				clickStep: [ :s | 
					s
						label: 'Open Review the parser';
						onChildFromBlock: [ :aRoot | aCard rows detect: [ :each | each titleText = 'Review the parser' ] ] ].
			aScripter pulseUntilReady ].
	self assert: aCard rows size equals: 3.
	self click: #newSession in: aScripter.
	self assert: (self dropdownFormIn: aScripter) notNil.
	aScripter
		clickStep: [ :s | 
			s
				label: 'Create from the dropdown';
				onSpaceRoot;
				id: #create ].
	aScripter pulseUntilReady.
	aSpaces := aWorld shownSpaces.
	self assert: aSpaces size equals: 4.
	self assert: (aSpaces first title beginsWith: 'Workbench').
	self
		assert: (aSpaces first root query // GtLWorkbenchToolElement) anyOne workbench
				== aWorkbench.
	(aSpaces copyFrom: 2 to: 3)
		do: [ :aSpace | 
			self
				assert: (aSpace root query // GtLWorkSessionToolElement) anyOne workSession
						== aWorkbench workSessions second ].
	self
		assert: (aSpaces last root query // GtLWorkSessionToolElement) anyOne workSession
				== aWorkbench workSessions last.
	self assert: aCard rows size equals: 4.
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'Start card' }
GtLWorkbenchScripterExamples >> startCardShowsWhyTheWorkbenchCouldNotBeActivated [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.13 an error of the activation is shown in the Start card instead of breaking GT''s Start section, which holds the other cards; the card keeps the error, and Inspect the error opens it, as GT''s error card does; a later activation rebinds the card'>
	| aCard aWorld aScripter anAnnouncer aWorkbench |
	anAnnouncer := Announcer new.
	aCard := GtLStartCardElement
			newInHomeActivating: [ self error: 'the lease file is unreadable' ].
	self
		assert: aCard shownNoteText
		equals: 'The workbench could not be activated: the lease file is unreadable'.
	self assert: (aCard query // #newSession) isEmpty.
	aWorld := GtLShownSpacesElement new
			constraintsDo: [ :c | 
				c horizontal matchParent.
				c vertical matchParent ];
			addChild: aCard;
			yourself.
	aScripter := BlScripter new
			extent: 1200 @ 900;
			element: aWorld;
			yourself.
	aScripter pulseUntilReady.
	self click: #'home-card-error' in: aScripter.
	self assert: aWorld shownSpaces size equals: 1.
	self
		assert: aWorld shownSpaces first title
		equals: 'Error: the lease file is unrea'.
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aCard listenToActivationsOf: anAnnouncer.
	anAnnouncer announce: (GtLWorkbenchActivated workbench: aWorkbench).
	aScripter pulseUntilReady.
	self assert: aCard workbench == aWorkbench.
	self
		assert: aCard shownNoteText
		equals: 'No work sessions yet: New session… starts one with its own GT image and agent'.
	self assert: (aCard query // #'home-card-error') isEmpty.
	^ aScripter
]

{ #category : 'Start card' }
GtLWorkbenchScripterExamples >> startCardWithoutWorkSessionsSaysHowToStart [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.13 the Start card of a workbench without work sessions says how to start one and offers New session; it shows no count and no empty list'>
	| aWorkbench aScripter aCard |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aScripter := self
			scripterOn: (GtLStartCardElement new workbench: aWorkbench)
			model: aWorkbench.
	aCard := (aScripter element query // GtLStartCardElement) anyOne.
	self
		assert: aCard shownNoteText
		equals: 'No work sessions yet: New session… starts one with its own GT image and agent'.
	self assert: aCard rows isEmpty.
	self assert: aCard countsText isEmpty.
	self assert: aCard sessionsList isVisible not.
	self assert: (aCard query // #newSession) anyOne isEnabled.
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'list' }
GtLWorkbenchScripterExamples >> stateChangeUpdatesOnlyItsRow [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-14.5 rows subscribe to their own work session: a change asks an update only of its row, without waiting for a probe'>
	| aScripter aList theRows aWorkSession |
	aScripter := self listShowsWorkSessions.
	aList := self listElementIn: aScripter.
	theRows := aList rows.
	aWorkSession := theRows first workSession.
	self assert: (theRows noneSatisfy: [ :each | each hasPendingUpdate ]).
	GtLWorkbenchExamples new
		writeHookRecord: 'stop'
		of: aWorkSession
		data: Dictionary new.
	aList workbench monitor consumeRegistry.
	self assert: theRows first hasPendingUpdate.
	self assert: theRows second hasPendingUpdate not.
	aScripter pulseUntilReady.
	self assert: theRows first hasPendingUpdate not.
	self assert: theRows first stateText equals: 'waiting for your prompt'.
	^ aScripter
]

{ #category : 'support' }
GtLWorkbenchScripterExamples >> tabLabelsOfTheLastPageIn: aScripter [
	^ ((aScripter element pages last contentElement query // BrTab) all
		collect: [ :each | each label asString ]) asArray
]

{ #category : 'fixtures' }
GtLWorkbenchScripterExamples >> tallScripterOn: anElement model: aModel [
	"Tall enough to show the whole request form, all its sections open (the Claude one included), without scrolling."

	| aScripter |
	aScripter := BlScripter new
			extent: 1600 @ 3550;
			model: aModel;
			element: (GtPager createWrappedOn: anElement);
			yourself.
	aScripter pulseUntilReady.
	^ aScripter
]

{ #category : 'examples - agent properties' }
GtLWorkbenchScripterExamples >> terminalRunBackOnOpusEstimatesAgainstTheOpusWindow [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.4 after the model changes and changes back, a Claude in Terminal run is estimated against the window of the model the transcript named last'>
	| aRequest aWorkSession aScripter aHeader |
	aRequest := GtLWorkbenchExamples new request.
	aWorkSession := (aRequest workbench create: aRequest) workSession.
	self
		write: (self
				transcriptLinesUsingModelsAndContexts: {'claude-opus-5-5' -> 40000.
						'claude-sonnet-5' -> 50000.
						'claude-opus-5-5' -> 300000})
		asTranscriptOf: aWorkSession.
	aWorkSession workbench monitor tick.
	self assert: aWorkSession activity latestModel equals: 'claude-opus-5-5'.
	aScripter := self toolOn: aWorkSession.
	aHeader := self headerIn: aScripter.
	self assert: aHeader contextLabel text asString equals: '≈30%'.
	self
		assert: aHeader contextTooltipText
		equals: 'Context used: 300000 of 1000000 tokens, estimated from the transcript and the run''s settings'.
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples - agent properties' }
GtLWorkbenchScripterExamples >> terminalRunOnOpusEstimatesAgainstItsOneMillionWindow [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.4 with the model default, a Claude in Terminal run on Opus is estimated against the 1M window that the live ACP check measured for claude-opus-5-5 through Bedrock'>
	| aRequest aWorkSession aScripter aHeader |
	aRequest := GtLWorkbenchExamples new request.
	self assert: aRequest spec agentKind settings contextSize equals: #modelDefault.
	aWorkSession := (aRequest workbench create: aRequest) workSession.
	self
		write: (self transcriptLinesUsingContexts: #(46000))
		asTranscriptOf: aWorkSession.
	aWorkSession workbench monitor tick.
	aScripter := self toolOn: aWorkSession.
	aHeader := self headerIn: aScripter.
	self assert: aHeader contextLabel text asString equals: '≈5%'.
	self
		assert: aHeader contextTooltipText
		equals: 'Context used: 46000 of 1000000 tokens, estimated from the transcript and the run''s settings'.
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchScripterExamples >> theUiShowsTheLeaseAsTheLastCheckReadIt [
	"Another GT image writes lease.lock behind the workbench. The UI process does not read the file: it shows the lease as last read, so it says nothing yet. The next check outside the UI process (the monitor's tick asks mayWrite) reads it, announces the change, and the tool and the UI process then say the workbench is read-only."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.5 the open Workbench tool and Work sessions card say the workbench is read-only once its next check found another GT image holding the lease; the UI process reads no file for it'>
	| aWorkbench aTool aScripter aFile |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	self assert: aWorkbench mayWrite.
	aTool := (GtLWorkbenchToolElement new workbench: aWorkbench) vExact: 400.
	aScripter := BlScripter new
			extent: 1200 @ 800;
			element: aTool;
			yourself.
	aScripter pulseUntilReady.
	self assert: (aTool noteText beginsWith: 'No work sessions yet').
	aFile := aWorkbench lease file.
	aFile parent ensureCreateDirectory.
	GtLCanonicalJson
		write: (Dictionary new
				at: 'holderId' put: 'another';
				at: 'vmSessionId' put: 'vm-another';
				at: 'imageDirectory' put: '/elsewhere';
				at: 'heartbeat' put: aWorkbench system now printString;
				yourself)
		toFile: aFile.
	self assert: (self inTheUiProcess: [ aWorkbench readOnlyReason ]) isNil.
	aScripter pulseUntilReady.
	self assert: (aTool noteText beginsWith: 'No work sessions yet').
	self assert: aWorkbench mayWrite not.
	aScripter pulseUntilReady.
	self
		assert: ((self inTheUiProcess: [ aWorkbench readOnlyReason ])
				beginsWith: GtLWorkbenchLease anotherWorkbenchImageText).
	self
		assert: (aTool noteText includesSubstring: GtLWorkbenchLease anotherWorkbenchImageText).
	self assert: (aTool query // #newSession) anyOne isEnabled not.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchScripterExamples >> theWorkbenchToolsNoteFollowsTheWorkSessions [
	"The Workbench tool says how to start while there is no work session, and the note goes once the first one is created."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.5 the open Workbench tool and Work sessions card say the same: how to start a work session while there is none, nothing once there is one'>
	| aWorkbench aRequest aTool aScripter anOperation |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	aTool := (GtLWorkbenchToolElement new workbench: aWorkbench) vExact: 400.
	aScripter := BlScripter new
			extent: 1200 @ 800;
			element: aTool;
			yourself.
	aScripter pulseUntilReady.
	self assert: (aTool noteText beginsWith: 'No work sessions yet').
	anOperation := aWorkbench create: aRequest.
	self assert: anOperation isDone description: [ anOperation summary ].
	aScripter pulseUntilReady.
	self assert: aWorkbench stateNote equals: ''.
	self assert: aTool noteText equals: ''.
	self
		assert: (aTool query // #'workbench-note') anyOne visibility
		equals: BlVisibility gone.
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'fixtures' }
GtLWorkbenchScripterExamples >> toolOn: aWorkSession [
	^ self
		scripterOn: (GtLWorkSessionToolElement new workSession: aWorkSession)
		model: aWorkSession
]

{ #category : 'support' }
GtLWorkbenchScripterExamples >> transcriptLinesUsingContexts: theTokenCounts [
	^ self
		transcriptLinesUsingModelsAndContexts: (theTokenCounts collect: [ :aCount | 'claude-opus-5-5' -> aCount ])
]

{ #category : 'support' }
GtLWorkbenchScripterExamples >> transcriptLinesUsingModelsAndContexts: theModelsAndCounts [
	"One prompt, then an answer per model and count whose usage puts the context at that count."

	^ {'{"type":"user","timestamp":"' , (GtLFakeClock utcStampAt: 0)
			, '","message":{"role":"user","content":"Read the sources."}}'}
		, (theModelsAndCounts
				collectWithIndex: [ :aModelAndCount :anIndex | 
					'{"type":"assistant","timestamp":"' , (GtLFakeClock utcStampAt: anIndex)
						, '","message":{"id":"m' , anIndex printString , '","model":"'
						, aModelAndCount key
						, '","content":[{"type":"text","text":"Read."}],"usage":{"input_tokens":10,"output_tokens":5,"cache_creation_input_tokens":0,"cache_read_input_tokens":'
						, (aModelAndCount value - 10) printString , '}}}' ])
]

{ #category : 'list' }
GtLWorkbenchScripterExamples >> twoWorkSessionsSideBySide [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-3.5 several work sessions open in the same navigation'>
	| aScripter aList theTools |
	aScripter := self selectingOpensWorkSessionTool.
	aList := self listElementIn: aScripter.
	aScripter
		doStep: [ :aStep | 
			aStep
				label: 'Open the second work session beside the first';
				block: [ aList openBeside: aList workbench workSessions second ] ].
	aScripter pulseUntilReady.
	self assert: aScripter element pages size equals: 3.
	theTools := (aScripter element query // GtLWorkSessionToolElement) all.
	self
		assert: (theTools collect: [ :each | each workSession title ]) asArray
		equals: #('Fix the debugger' 'Review the parser').
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'support' }
GtLWorkbenchScripterExamples >> type: aString into: anEditorId in: aScripter [
	aScripter
		doStep: [ :s | 
			s
				label: 'Clear ' , anEditorId;
				action: [ :anEditor | anEditor text: '' ];
				id: anEditorId ].
	aScripter pulseUntilReady.
	aScripter
		clickStep: [ :s | 
			s
				label: 'Focus ' , anEditorId;
				id: anEditorId ].
	aScripter
		typeStep: [ :s | 
			s
				label: 'Type ' , aString;
				text: aString ].
	aScripter pulseUntilReady
]

{ #category : 'examples' }
GtLWorkbenchScripterExamples >> viewsUnderTheHeaderFollowTheStatus [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-14.5 every view of the work session updates on its announcements: after Stop agent and Stop image the Overview and the Gates show Stopped, as the header does'>
	| aWorkSession aScripter theTexts |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aScripter := self toolOn: aWorkSession.
	self selectTab: 'Overview' in: aScripter.
	self
		assert: ((self visibleViewTextsIn: aScripter)
				anySatisfy: [ :each | each beginsWith: 'Running' ]).
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Stop the agent';
				id: #stopAgent ].
	aScripter pulseUntilReady.
	self clickLifecycleAction: #stopImage in: aScripter.
	self assert: aWorkSession status state equals: GtLWorkSessionState stopped.
	theTexts := self visibleViewTextsIn: aScripter.
	self
		assert: (theTexts includes: aWorkSession status label)
		description: [ theTexts printString ].
	self assert: (theTexts noneSatisfy: [ :each | each beginsWith: 'Running' ]).
	self selectTab: 'Menu items' in: aScripter.
	theTexts := self visibleViewTextsIn: aScripter.
	self
		assert: (theTexts anySatisfy: [ :each | each beginsWith: 'needs Running' ])
		description: [ theTexts printString ].
	self
		assert: (theTexts noneSatisfy: [ :each | each includesSubstring: 'while Running' ]).
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'accessing' }
GtLWorkbenchScripterExamples >> visibleViewTextsIn: aScripter [
	"The texts the work session tool shows below its header, in its views."

	| aViews |
	aViews := (aScripter element query // GtLWorkSessionToolElement) anyOne
			children last.
	^ (((aViews query // BrLabel) all collect: [ :each | each ])
		, ((aViews query // BlTextElement) all collect: [ :each | each ])
		select: [ :each | each isVisibleInSpace ])
		collect: [ :each | each text asString ]
]

{ #category : 'examples - work session' }
GtLWorkbenchScripterExamples >> workSessionHeaderShowsTheTitleAndNoClippedButton [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-14.1 agent-workbench/request-4.4 agent-workbench/request-4.7 the work-session tool header, at the inspector''s default width, shows the title and every header button inside the header, for a Stopped and a Running session; the title row holds the session bar, the title, the status badge and, at the right, the header buttons and the Lifecycle and Actions dropdowns; the status badge sits right after the session name, then what the badge does not say (the status''s reason, nothing for a working agent without a running tool); a long title that leaves no room for the header buttons keeps them inside the header, on a line under the title, and a title longer than the header is cut before the state is pushed away'>
	| theScripters aLongTitle |
	aLongTitle := 'A very long work session title that does not fit into the header of a pane'.
	theScripters := {GtLWorkbenchExamples new stoppedWorkSession.
			GtLWorkbenchExamples new createdWorkSession.
			GtLWorkbenchExamples new stoppedWorkSession
				rename: aLongTitle;
				yourself}
			collect: [ :aWorkSession | 
				| aScripter aHeader theRight theButtons aReason |
				aScripter := self
						scripterOn: aWorkSession gtDefaultInspectorTool
						model: aWorkSession workbench.
				aHeader := (aScripter element query // GtLWorkSessionHeaderElement) anyOne.
				self assert: aHeader toolbarIds size >= 1.
				self assert: aHeader titleLabel text asString equals: aWorkSession title.
				self assert: aHeader titleLabel width > 100.
				self assert: aHeader isToolbarTopRight equals: aWorkSession title size < 40.
				self assert: aHeader details isExpanded not.
				self assert: aHeader stateText equals: aWorkSession statusBadge printString.
				theRight := aHeader boundsInSpace right - aHeader padding right.
				aReason := aHeader stateReasonPane.
				self
					assert: aHeader badge boundsInSpace left >= aHeader titleLabel boundsInSpace right.
				self assert: aHeader badge boundsInSpace right <= theRight.
				self assert: aHeader badge width > 20.
				self assert: aReason boundsInSpace left >= aHeader badge boundsInSpace right.
				theButtons := aHeader toolbar items asOrderedCollection
						addAll: (aHeader query // #'work-session-lifecycle') all;
						addAll: (aHeader query // #'work-session-actions') all;
						yourself.
				self
					assert: theButtons size
					equals: aHeader toolbarIds size + aHeader runModesDropdownIds size + 2.
				self
					assert: (theButtons
							allSatisfy: [ :each | 
								each boundsInSpace right <= theRight
									and: [ each width > 0
											and: [ aHeader isToolbarTopRight
													ifTrue: [ each boundsInSpace left > aReason boundsInSpace right ]
													ifFalse: [ each boundsInSpace top >= aHeader titleLabel boundsInSpace bottom ] ] ] ]).
				self assertNoRenderingErrorsIn: aScripter.
				aScripter ].
	^ theScripters second
]

{ #category : 'Start card' }
GtLWorkbenchScripterExamples >> workbenchCardIsInTheStartSectionAfterTheChatCard [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.13 agent-workbench/request-10.5 the workbench card is a card of GT''s Start section, an extension of Gt4Llm-Workbench, after the Chat card and dressed as it is: 350 by 400, its shadow, and its definition one click away; the separate Agent Workbench section is gone. while the workbench is enabled, building the card method makes no card and activates nothing: only its stencil does, when the home shows it'>
	| aMethod theSubscriptions aCard aWorkbench anElement theAptitudes |
	aMethod := GtHomeMultiCardGetStartedSection >> #gtLWorkbenchCard.
	self assert: (aMethod hasPragmaNamed: #gtSectionCard).
	self assert: aMethod package name equals: 'Gt4Llm-Workbench'.
	self assert: (GtHome includesSelector: #gtLWorkbenchSection) not.
	self assert: (Smalltalk hasClassNamed: #GtLWorkbenchHomeSection) not.
	theSubscriptions := GtLWorkbenchActivation announcer numberOfSubscriptions.
	aCard := GtLWorkbenchActivation
			useEnablement: GtLWorkbenchEnablementExamples new enabledWorkbenchNotYetActive
			during: [ GtHomeMultiCardGetStartedSection new gtLWorkbenchCard ].
	self
		assert: GtLWorkbenchActivation announcer numberOfSubscriptions <= theSubscriptions.
	self assert: aCard priority equals: 60.
	self
		assert: aCard priority > GtHomeMultiCardGetStartedSection new gtLlmCard priority.
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	anElement := GtHomeMultiCardGetStartedSection new
			gtLWorkbenchCardActivating: [ aWorkbench ].
	self assert: anElement workbench == aWorkbench.
	(self scripterOn: anElement model: aWorkbench) pulseUntilReady.
	self assert: anElement extent equals: 350 @ 400.
	theAptitudes := OrderedCollection new.
	anElement aptitude
		allActorsDepthFirstDo: [ :each | theAptitudes add: each class ].
	self assert: (theAptitudes includes: BrShadowAptitude).
	self assert: (theAptitudes includes: GtPhlowBrowseDefinitionAptitude).
	^ anElement
]

{ #category : 'examples - workbench' }
GtLWorkbenchScripterExamples >> workbenchTableAndMonitorUpdateLive [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-14.1 the workbench Table shows a work session''s new state without reopening, and the Monitor view shows a new tick'>
	| aWorkSession aWorkbench aTable aMonitorView aTableElement aMonitorElement theTexts |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkbench := aWorkSession workbench.
	aTableElement := (aWorkbench gtWorkSessionsFor: GtPhlowEmptyView new)
			asElementDo: [ :each | each ].
	aMonitorElement := (aWorkbench monitor gtMonitorFor: GtPhlowEmptyView new)
			asElementDo: [ :each | each ].
	aTable := BlScripter new element: aTableElement.
	aMonitorView := BlScripter new element: aMonitorElement.
	theTexts := [ :aScripter | (aScripter element query // BrLabel) all collect: [ :each | each text asString ] ].
	self
		assert: ((theTexts value: aTable) anySatisfy: [ :each | each beginsWith: 'Running' ]).
	self assert: aWorkSession stopAgent isDone.
	self assert: aWorkSession stopImage isDone.
	aTable pulseUntilReady.
	self
		assert: ((theTexts value: aTable) anySatisfy: [ :each | each beginsWith: 'Stopped' ]).
	self
		assert: ((theTexts value: aMonitorView) includes: aWorkbench monitor ticks printString).
	aWorkbench monitor tick.
	aMonitorView pulseUntilReady.
	self
		assert: ((theTexts value: aMonitorView) includes: aWorkbench monitor ticks printString).
	^ aTable
]

{ #category : 'examples - workbench image' }
GtLWorkbenchScripterExamples >> workbenchToolDeletesUnusedSessionsAfterItsPlan [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-14.3 Delete unused sessions… in the Workbench tool lists what it deletes and the steps of Delete, and deletes only after Confirm'>
	| aWorkSession aWorkbench aScripter |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aWorkbench := aWorkSession workbench.
	aWorkbench system clock advance: 8 days.
	aScripter := self
			scripterOn: aWorkbench gtDefaultInspectorTool
			model: aWorkbench.
	self
		openSubmenu: #'workbench-delete-unused'
		of: #'workbench-actions'
		in: aScripter.
	aScripter
		assertStep: [ :s | 
			s
				label: 'The plan names the unused session';
				onSpaceRoot;
				exists;
				id: (#unused , aWorkSession name) asSymbol ].
	self assert: aWorkSession directory exists.
	self
		assert: ((aScripter space root query // GtLDeleteUnusedElement) anyOne children
				anySatisfy: [ :each | 
					(each isKindOf: BrLabel)
						and: [ each text asString includesSubstring: 'commit point' ] ]).
	aScripter
		clickStep: [ :s | 
			s
				label: 'Confirm';
				onSpaceRoot;
				id: #confirm ].
	aScripter pulseUntilReady.
	self assert: aWorkSession directory exists not.
	self assert: aWorkbench workSessions isEmpty.
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'tool' }
GtLWorkbenchScripterExamples >> workbenchToolListsAndOpensWorkSessions [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-3.5 workbench phlow tool: the Sessions tab first; the selected row is highlighted and opens in the next pane'>
	| aWorkbench aScripter aList |
	aWorkbench := self workbenchWithTwoSessions.
	aScripter := self
			scripterOn: aWorkbench gtDefaultInspectorTool
			model: aWorkbench.
	aList := (aScripter element query // GtLWorkbenchToolElement) anyOne
			listElement.
	self
		assert: (aList rows collect: [ :each | each titleText ]) asArray
		equals: #('Fix the debugger' 'Review the parser').
	self assert: aList selectedRows isEmpty.
	aScripter
		doStep: [ :s | 
			s
				label: 'Select the second row (entity 1 is the Uncategorised header)';
				block: [ aList list selectOne: 3 ] ].
	aScripter pulseUntilReady.
	self
		assert: (aList selectedRows collect: [ :each | each titleText ]) asArray
		equals: #('Review the parser').
	self
		assert: (aScripter element query // GtLWorkSessionToolElement) anyOne workSession
				== aWorkbench workSessions second.
	aScripter
		clickStep: [ :s | 
			s
				label: 'Click the first row';
				onChildFromBlock: [ :anElement | aList rows first ] ].
	aScripter pulseUntilReady.
	self
		assert: (aList selectedRows collect: [ :each | each titleText ]) asArray
		equals: #('Fix the debugger').
	self assert: aScripter element pages size equals: 2.
	self
		assert: (aScripter element query // GtLWorkSessionToolElement) anyOne workSession
				== aWorkbench workSessions first.
	self
		assert: (aScripter element query // GtLWorkSessionHeaderElement) anyOne
				isToolbarTopRight.
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples - workbench image' }
GtLWorkbenchScripterExamples >> workbenchToolServesTheWorkbenchMcpToolsAndOpensTheWorkbenchAgent [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-13.1 agent-workbench/client-2.5 from the Workbench tool the user serves the workbench MCP tools on a port (recorded in settings.json) and opens the workbench agent, whose .mcp.json points at that port'>
	| aWorkbench aScripter aFolder aSettings aMcpJson aCommand |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aFolder := aWorkbench layout root fileSystem / 'home' / 'gt'
			/ 'Claude-workbench'.
	aWorkbench changeSettingAt: #workbenchAgentFolder to: aFolder fullName.
	aWorkbench workbenchMcpToolsService server: GtLExampleMcpServer new.
	aScripter := self
			scripterOn: aWorkbench gtDefaultInspectorTool
			model: aWorkbench.
	self
		clickMenuItem: #'workbench-serve-workbench-tools'
		of: #'workbench-actions'
		in: aScripter.
	self assert: aWorkbench workbenchMcpToolsService isRunning.
	self assert: aWorkbench workbenchMcpToolsService port equals: 8349.
	aSettings := aWorkbench readSettings.
	self assert: aSettings workbenchMcpToolsPort equals: 8349.
	self assert: aSettings workbenchAgentFolder equals: aFolder fullName.
	aMcpJson := NeoJSONReader fromString: (aFolder / '.mcp.json') contents.
	self
		assert: (((aMcpJson at: 'mcpServers') at: 'workbench') at: 'url')
		equals: 'http://127.0.0.1:8349/'.
	self
		clickMenuItem: #'workbench-open-workbench-agent'
		of: #'workbench-actions'
		in: aScripter.
	aCommand := aWorkbench system host processes commands last.
	self assert: aCommand executable equals: '/usr/bin/osascript'.
	self
		assert: (aCommand arguments
				anySatisfy: [ :each | each includesSubstring: (aFolder / 'launch-workbench-agent.sh') fullName ]).
	self
		assert: ((aFolder / 'launch-workbench-agent.sh') contents
				includesSubstring: '--mcp-config ' , (GtLCommand shellQuoted: (aFolder / '.mcp.json') fullName)).
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'Start card' }
GtLWorkbenchScripterExamples >> workbenchWithThreeSessionsOfThreeMinutes [
	<gtExample>
	| aWorkbench |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	{'Fix the debugger' -> 'z-debugger'.
		'Review the parser' -> 'y-parser'.
		'Epicea log growth' -> 'x-epicea'}
		do: [ :aTitleAndFolder | 
			self
				assert: (aWorkbench
						create: ((GtLWorkbenchExamples new requestIn: aWorkbench)
								title: aTitleAndFolder key;
								folderName: aTitleAndFolder value;
								yourself)) isDone.
			aWorkbench system clock advance: 1 minute ].
	self assert: aWorkbench workSessions first stopAgent isDone.
	self assert: aWorkbench workSessions first stopImage isDone.
	^ aWorkbench
]

{ #category : 'fixtures' }
GtLWorkbenchScripterExamples >> workbenchWithTwoSessions [
	<gtExample>
	| aWorkbench aRequest |
	aWorkbench := GtLWorkbenchExamples new createdWorkSession workbench.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	aRequest title: 'Review the parser'.
	self assert: (aWorkbench create: aRequest) isDone.
	self assert: aWorkbench workSessions size equals: 2.
	^ aWorkbench
]

{ #category : 'support' }
GtLWorkbenchScripterExamples >> write: theLines asTranscriptOf: aWorkSession [
	| aTranscript |
	aTranscript := aWorkSession agentHome
			/ ('transcript-' , aWorkSession name , '.jsonl').
	aTranscript
		writeStreamDo: [ :aStream | 
			theLines
				do: [ :each | 
					aStream
						nextPutAll: each;
						lf ] ].
	GtLWorkbenchExamples new
		writeHookRecord: 'sessionstart'
		of: aWorkSession
		data: (Dictionary new
				at: 'session_id' put: aWorkSession agent currentConversation conversationId;
				at: 'transcript_path' put: aTranscript fullName;
				yourself)
]
