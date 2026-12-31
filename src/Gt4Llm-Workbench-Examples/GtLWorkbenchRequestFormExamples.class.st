"
I test the New session form ({{gtClass:GtLWorkSessionRequestElement}}), with BlScripter driving the real form on a request of a fake workbench.

The form is hosted in an inspector on the request, as GT shows it ({{gtMethod:GtLWorkbenchRequestFormExamples>>#scripterOnFormOf:}}).

The form edits its request ({{gtClass:GtLWorkSessionRequest}}) on every keystroke, starting from a profile. I cover:
- the layout: the profiles are on the left, each section sums up its settings in one line and opens like the method coder, and the plan of Create shows in one line ({{gtMethod:GtLWorkbenchRequestFormExamples>>#formSectionsSumUpTheirSettingsAndOpenOnAClick}}); the profile stays the starting point and says what changed
- the choices: the form sets the window (A GT window, No window, Headless), the Claude setup and its folder, and the model settings ({{gtMethod:GtLWorkbenchRequestFormExamples>>#windowChoiceSetsTheVmAndTheWorldsAndSaysWhatEachDoes}}); also the agent folder inside the work session's folder, the skill folders and the Instructions page
- MCP servers: the image's servers show as rows with their ports, and servers are added and removed before Create ({{gtMethod:GtLWorkbenchRequestFormExamples>>#formSelectsTheMcpServersOfTheNewSession}}); known servers a client package defines are offered, and a name used twice is refused in the editor
- continuing a conversation: the Spotter of the conversations is used from the keyboard or with a pasted id, and Keep the other transcripts is offered through ACP ({{gtMethod:GtLWorkbenchRequestFormExamples>>#conversationFoundInTheSpotterFillsTheRequest}}); the Spotter searches in background processes, so these examples pulse for up to two seconds until its rows show
- problems: a refused or half typed edit is a problem of the form and disables Create until that part is edited again ({{gtMethod:GtLWorkbenchRequestFormExamples>>#aRefusedEditShowsAsAProblemOfTheForm}})
- the New session dropdown, which keeps the workbench's draft request and its own size ({{gtMethod:GtLWorkbenchRequestFormExamples>>#newSessionDropdownKeepsTheDraftAndItsSize}})

The Claude setups and MCP servers defined for the examples are offered only on workbenches that name them, so a user's form never shows them ({{gtMethod:GtLWorkbenchRequestFormExamples>>#exampleExtensionsAreOfferedOnlyOnExampleWorkbenches}}).

{{gtExample:GtLWorkbenchRequestFormExamples>>#formSectionsSumUpTheirSettingsAndOpenOnAClick|codeExpanded=false|previewExpanded=true|previewHeight=450}}
"
Class {
	#name : 'GtLWorkbenchRequestFormExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-UI',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'UI'
}

{ #category : 'examples' }
GtLWorkbenchRequestFormExamples >> aHalfTypedFieldLeavesNoProblemOnceItsPartIsReplaced [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.7 the form edits the request on every keystroke, so a field typed only half way is refused while it does not read; choosing another Claude setup replaces the part of that field, and its refusal goes with it: Create is enabled again'>
	| aRequest aScripter aForm |
	aRequest := self request.
	aScripter := self scripterOnFormOf: aRequest.
	aForm := (aScripter element query // GtLWorkSessionRequestElement) anyOne.
	self click: #'claude-bedrock-more' in: aScripter.
	self
		type: 'opus='
		into: #'claude-bedrock-models'
		in: aScripter.
	self assert: aForm problemTexts size equals: 1.
	self assert: (aForm problemTexts first beginsWith: 'Claude Code: ').
	self assert: aForm isCreateEnabled not.
	self click: #'claude-setup-none' in: aScripter.

	self assert: aForm problemTexts isEmpty.
	self assert: aForm isCreateEnabled.
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchRequestFormExamples >> aRefusedEditShowsAsAProblemOfTheForm [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.7 a refused edit is a problem of the request, so the form shows it as it shows the others and disables Create until an edit of that part is done; its source is the part as the form names it: a port typed outside 1-65535'>
	| aRequest aScripter aForm |
	aRequest := self request.
	aScripter := self scripterOnFormOf: aRequest.
	aForm := (aScripter element query // GtLWorkSessionRequestElement) anyOne.
	self
		type: '99999'
		into: #controlPort
		in: aScripter.
	self
		assert: aForm problemTexts
		equals: #('Ports: a port is a whole number from 1 to 65535, not 99999').
	self assert: aForm isCreateEnabled not.
	aScripter
		keyPressStep: [ :s | 
			s
				label: 'Delete the last digit';
				key: BlKeyboardKey backspace ].
	aScripter pulseUntilReady.
	self assert: (aRequest explicitPortForService: 'control') equals: 9999.
	self assert: aForm problemTexts isEmpty.
	self assert: aForm isCreateEnabled.
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchRequestFormExamples >> aServerOfTheSameNameIsRefusedInTheEditorOnly [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.7 the MCP editor of the form refuses a server whose name another server has in the editor, before it asks the request: the request keeps no refusal, so cancelling the draft leaves Create enabled'>
	| aRequest aScripter aForm |
	aRequest := self request.
	aScripter := self scripterOnFormOf: aRequest.
	aForm := (aScripter element query // GtLWorkSessionRequestElement) anyOne.
	self addMcpServer: #http in: aScripter.
	self
		type: 'mcp'
		into: #'mcp-editor-name'
		in: aScripter.
	self
		type: 'https://docs.example.com/mcp'
		into: #'mcp-editor-url'
		in: aScripter.
	self click: #'mcp-editor-add' in: aScripter.
	self
		assert: (aScripter element query // #'mcp-editor-problems') anyOne text asString
		equals: 'there is already an MCP server named mcp'.
	self assert: aRequest validate isEmpty.
	self assert: aForm isCreateEnabled.
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'private' }
GtLWorkbenchRequestFormExamples >> addMcpServer: aChoice in: aScripter [
	"Through the Add dropdown of the MCP servers section, as a user does."

	self click: #'mcp-add' in: aScripter.
	aScripter
		clickStep: [ :s | 
			s
				label: 'Choose ' , aChoice , ' in the Add dropdown';
				onSpaceRoot;
				id: ('mcp-add-' , aChoice) asSymbol ].
	aScripter pulseUntilReady
]

{ #category : 'examples' }
GtLWorkbenchRequestFormExamples >> agentFolderInsideTheWorkSessionFolder [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-2.2 the form offers the agent folder inside the session folder; Create puts it there'>
	| aRequest aScripter aWorkSession |
	aRequest := self request.
	aScripter := self scripterOnFormOf: aRequest.
	self click: #insideWorkSession in: aScripter.
	self
		assert: aRequest draftSpec agentFolderPolicy formChoice
		equals: #insideWorkSession.
	self click: #create in: aScripter.
	aWorkSession := aRequest workbench workSessions anyOne.
	self
		assert: aWorkSession agentFolder directory parent
		equals: aWorkSession directory.
	self assert: (aWorkSession agentFolder directory / 'CLAUDE.md') exists.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchRequestFormExamples >> anotherImageMcpServerOfTheFormIsStartedByTheImage [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.12 another MCP server of the image added in the New session form is started by the image at startup: the spec gets its Start MCP server step, and removing the server removes the step'>
	| aRequest aWorkSession |
	aRequest := self request.
	self assert: aRequest addMcpService == aRequest.
	aRequest addMcpService.
	self
		assert: ((aRequest mcpServices collect: [ :each | each name ]) asArray last: 2)
		equals: #('mcp-2' 'mcp-3').
	self
		assert: (aRequest spec startupSteps anySatisfy: [ :each | each startsService: 'mcp-2' ]).
	aRequest removeServiceNamed: 'mcp-3'.
	self
		assert: (aRequest spec startupSteps noneSatisfy: [ :each | each startsService: 'mcp-3' ]).
	aWorkSession := (aRequest workbench create: aRequest) workSession.
	self
		assert: ((GtLWorkSessionDescriptor readFromDirectory: aWorkSession directory) spec
				startupSteps anySatisfy: [ :each | each startsService: 'mcp-2' ]).
	^ aRequest
]

{ #category : 'support' }
GtLWorkbenchRequestFormExamples >> click: anId in: aScripter [
	aScripter
		clickStep: [ :s | 
			s
				label: 'Click ' , anId;
				id: anId ].
	aScripter pulseUntilReady
]

{ #category : 'examples' }
GtLWorkbenchRequestFormExamples >> continuingThroughAcpOffersToKeepTheOtherTranscripts [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.11 continuing a conversation through ACP, the form notes that Create renames the other transcripts of the conversation and offers Keep the other transcripts, which the request takes'>
	| aResume aWorkbench aRequest aScripter aForm |
	aResume := GtLWorkbenchContinueConversationExamples new.
	aWorkbench := aResume acpWorkbench.
	aRequest := aResume acpRequestContinuingIn: aWorkbench.
	aScripter := self scripterOnFormOf: aRequest.
	aForm := (aScripter element query // GtLWorkSessionRequestElement) anyOne.
	self
		assert: (aScripter element query // #keepOtherTranscripts) anyOne parent isVisible.
	self
		assert: (aForm noteTexts
				anySatisfy: [ :each | each includesSubstring: 'through ACP, Create renames the other transcripts' ]).
	self click: #keepOtherTranscripts in: aScripter.
	self assert: aRequest keepsOriginalTranscript.
	self
		assert: (aForm noteTexts
				noneSatisfy: [ :each | each includesSubstring: 'through ACP, Create renames the other transcripts' ]).
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchRequestFormExamples >> conversationComesFirstAndTheFolderNameIsInTheLastSection [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-11.1 the conversation is the first part of the New session form, above the title and the sections, and the Agent section no longer has it; the folder name is in the last section, collapsed; a form for a request that continues a conversation shows that conversation with Clear'>
	| aRequest aResume aScripter aForm aBlock aContinuing theSections |
	aRequest := self request.
	aResume := GtLWorkbenchContinueConversationExamples new.
	aResume addConversationsTo: aRequest workbench.
	aScripter := GtLWorkbenchScripterExamples new
			scripterOn: (GtLWorkSessionRequestElement new request: aRequest)
			model: aRequest.
	aForm := (aScripter element query // GtLWorkSessionRequestElement) anyOne.
	aBlock := (aScripter element query // #conversationBlock) anyOne.
	self assert: aBlock isVisibleInSpace.
	self
		assert: aBlock boundsInSpace bottom
				<= (aScripter element query // #title) anyOne boundsInSpace top.
	self
		assert: aBlock boundsInSpace bottom
				<= (aScripter element query // #'section-image') anyOne boundsInSpace top.
	self assert: (aForm isSectionExpanded: #folder) not.
	self assert: (aScripter element query // #folderName) all isEmpty.
	theSections := OrderedCollection new.
	aForm
		allChildrenBreadthFirstDo: [ :each | 
			| anId |
			anId := each id asSymbol ifNil: [ '' ].
			((anId beginsWith: 'section-')
				and: [ (#('section-header-' 'section-content-')
						anySatisfy: [ :aPrefix | anId beginsWith: aPrefix ]) not ])
				ifTrue: [ theSections add: each ] ].
	self assert: theSections size > 2.
	self
		assert: (theSections detectMax: [ :each | each boundsInSpace top ]) id asSymbol
		equals: #'section-folder'.
	self click: #'section-header-agentFolder' in: aScripter.
	self
		assert: ((aScripter element query // #'section-agentFolder') anyOne query
				// #continueConversationSearch) all isEmpty.
	aContinuing := self request.
	aResume addConversationsTo: aContinuing workbench.
	aContinuing
		continueConversation: (aContinuing continuableConversations conversationWithId: aResume conversationId).
	aForm := GtLWorkSessionRequestElement new request: aContinuing.
	self assert: aForm conversationField isClearConversationShown.
	self
		assert: (aForm conversationField conversationText
				beginsWith: 'Continues Debugger stack filter').
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchRequestFormExamples >> conversationFoundInTheSpotterFillsTheRequest [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.11 agent-workbench/request-11.1 the form starts with a new conversation; its Continue in a new work session… opens the Spotter of the conversations the agent can continue, the latest first, searched as the user types; acting on one fills the request (the conversation line and the title) and closes the Spotter; Clear goes back to a new conversation and empties the title it gave; Terminal offers no Keep the other transcripts'>
	| aRequest aResume aScripter aForm anId theScripting |
	aRequest := self request.
	aRequest title: ''.
	aResume := GtLWorkbenchContinueConversationExamples new.
	aResume addConversationsTo: aRequest workbench.
	anId := aResume conversationId.
	theScripting := GtLWorkbenchScripterExamples new.
	aScripter := self scripterOnFormOf: aRequest.
	aForm := (aScripter element query // GtLWorkSessionRequestElement) anyOne.
	self
		assert: aForm conversationField conversationText
		equals: 'New conversation'.
	self assert: aForm conversationField isClearConversationShown not.
	self click: #continueConversationSearch in: aScripter.
	self assert: (theScripting spotterIn: aScripter) notNil.
	self
		assert: (theScripting
				pulse: aScripter
				until: [ (theScripting spotterRowsIn: aScripter) size = 2 ]).
	self
		assert: ((theScripting spotterRowsIn: aScripter) collect: [ :each | each copyUpTo: $  ])
				asSet
		equals: #('Debugger' 'Live') asSet.
	self assert: aRequest isContinuingAConversation not.
	self
		assert: (theScripting
				search: 'fix-the-debugger'
				inSpotterOf: aScripter
				until: [ :theRows | theRows size = 1 ]).
	self pressEnterIn: aScripter.
	self
		assert: (theScripting pulse: aScripter until: [ aRequest conversationToContinue notNil ]).
	self assert: aRequest conversationToContinue conversationId equals: anId.
	self
		assert: (theScripting
				pulse: aScripter
				until: [ (theScripting spotterIn: aScripter) isNil ]).
	self
		assert: aForm conversationField conversationText
		equals: 'Continues Debugger stack filter (' , anId , ') · folder '
				, aResume deletedFolderPath , ' (folder deleted)'.
	self
		assert: (aScripter element query // #title) anyOne text asString
		equals: 'Debugger stack filter'.
	self assert: aForm problemTexts isEmpty.
	self assert: aForm isCreateEnabled.
	self assert: aForm conversationField isClearConversationShown.
	self assert: (self isShown: #keepOtherTranscripts in: aScripter) not.
	self click: #clearConversation in: aScripter.
	self assert: aRequest conversationToContinue isNil.
	self assert: aRequest isContinuingAConversation not.
	self
		assert: aForm conversationField conversationText
		equals: 'New conversation'.
	self assert: aForm conversationField isClearConversationShown not.
	self
		assert: (aScripter element query // #title) anyOne text asString
		equals: ''.
	self assert: aForm isCreateEnabled.
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchRequestFormExamples >> conversationSpotterIsUsedFromTheKeyboard [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-11.1 the search of the conversations'' Spotter has the focus when it opens; the arrows mark a row and Enter chooses the marked one; Escape closes it and chooses nothing'>
	| aRequest aResume aScripter theScripting theRows |
	aRequest := self request.
	aResume := GtLWorkbenchContinueConversationExamples new.
	aResume addConversationsTo: aRequest workbench.
	theScripting := GtLWorkbenchScripterExamples new.
	aScripter := self scripterOnFormOf: aRequest.
	self click: #continueConversationSearch in: aScripter.
	self
		assert: (theScripting
				pulse: aScripter
				until: [ (theScripting spotterRowsIn: aScripter) size = 2 ]).
	self pressKey: BlKeyboardKey escape in: aScripter.
	self
		assert: (theScripting
				pulse: aScripter
				until: [ (theScripting spotterIn: aScripter) isNil ]).
	self assert: aRequest isContinuingAConversation not.
	self click: #continueConversationSearch in: aScripter.
	self
		assert: (theScripting
				pulse: aScripter
				until: [ (theScripting spotterRowsIn: aScripter) size = 2 ]).
	theRows := theScripting spotterRowsIn: aScripter.
	self pressKey: BlKeyboardKey arrowDown in: aScripter.
	self pressEnterIn: aScripter.
	self
		assert: (theScripting pulse: aScripter until: [ aRequest conversationToContinue notNil ]).
	self assert: (theRows second beginsWith: aRequest conversationToContinue title).
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchRequestFormExamples >> exampleExtensionsAreOfferedOnlyOnExampleWorkbenches [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.8 a client adds a Claude setup as a subclass and the form offers it; setups that exist for the examples are offered only on workbenches that name them'>
	| aFresh anExampleWorkbench aRequest anEnvironment aForm |
	aFresh := GtLWorkbenchExamples new memoryWorkbench.
	self
		assert: ((aFresh formChoicesUnder: GtLClaudeSetup) collect: [ :each | each key ])
				asArray
		equals: #(#none #bedrock).
	anExampleWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	anExampleWorkbench system
		exampleFormChoiceClasses: {GtLExampleGatewayClaudeSetup}.
	self
		assert: ((anExampleWorkbench formChoicesUnder: GtLClaudeSetup)
				collect: [ :each | each key ]) asArray
		equals: #(#none #bedrock #exampleGateway).

	aRequest := GtLWorkbenchExamples new requestIn: anExampleWorkbench.
	aForm := GtLWorkSessionRequestElement new request: aRequest.
	aForm expandAllSections.
	self assert: (aForm query // #'claude-setup-exampleGateway') all size equals: 1.
	self
		assert: (((GtLWorkSessionRequestElement new
				request: (GtLWorkbenchExamples new requestIn: aFresh))
				expandAllSections;
				yourself) query // #'claude-setup-exampleGateway') all isEmpty.
	aRequest useClaudeSetupChoice: #exampleGateway.
	anEnvironment := anExampleWorkbench resolvedAgentEnvironmentFor: aRequest spec.
	self
		assert: (anEnvironment at: 'ANTHROPIC_BASE_URL')
		equals: 'https://llm-gateway.example.com'.
	self assert: (anEnvironment includesKey: 'AWS_PROFILE') not.
	^ aRequest
]

{ #category : 'examples' }
GtLWorkbenchRequestFormExamples >> formChoosesTheClaudeSetupAndItsFolder [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.8 the form chooses the Claude setup: None keeps the Claude folder (empty: Claude''s default), takes another folder and offers Log in; with Bedrock it takes an AWS profile and region and keeps the folder'>
	| aRequest aScripter aForm aCount |
	aRequest := self request.
	aRequest workbench terminalApplication: GtLExampleTerminalApplication new.
	aScripter := self scripterOnFormOf: aRequest.
	aForm := (aScripter element query // GtLWorkSessionRequestElement) anyOne.
	self assert: (self isShown: #'claude-login' in: aScripter) not.
	self assert: (self isShown: #'claude-aws-profile' in: aScripter).
	self click: #'claude-setup-none' in: aScripter.
	self
		assert: (aScripter element query // #'claude-folder') anyOne text asString
		equals: ''.
	self assert: (self isShown: #'claude-aws-profile' in: aScripter) not.
	self assert: (self isShown: #'claude-login' in: aScripter).
	self
		assert: (aForm summaryOf: #claude)
		equals: '~/.claude · no settings written'.
	GtLWorkbenchScripterExamples new
		type: '/Users/someone/.claude-work'
		into: #'claude-folder'
		in: aScripter.
	self
		assert: aRequest spec agentKind setup claudeFolder
		equals: '/Users/someone/.claude-work'.
	aCount := aRequest workbench system host processes commands size.
	self click: #'claude-login' in: aScripter.
	self
		assert: aRequest workbench system host processes commands size
		equals: aCount + 1.
	self click: #'claude-setup-bedrock' in: aScripter.
	GtLWorkbenchScripterExamples new
		type: 'gt-dev'
		into: #'claude-aws-profile'
		in: aScripter.
	self assert: aRequest spec agentKind setup class equals: GtLBedrockClaudeSetup.
	self assert: aRequest spec agentKind setup awsProfile equals: 'gt-dev'.
	self
		assert: aRequest spec agentKind setup claudeFolder
		equals: '/Users/someone/.claude-work'.
	self assert: (self isShown: #'claude-login' in: aScripter) not.

	self assert: aForm isCreateEnabled.
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchRequestFormExamples >> formClaudeSectionSetsTheClaudeSettings [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.5 agent-workbench/request-12.4 the New session form''s Model section sets the Claude Code settings: model, context window, effort, permission mode and a language typed under Other…; its summary sums them up, and the Claude Code section sums up the setup'>
	| aRequest aScripter aForm aSettings |
	aRequest := self request.
	aScripter := self scripterOnFormOf: aRequest.
	aForm := (aScripter element query // GtLWorkSessionRequestElement) anyOne.
	self
		assert: (aForm summaryOf: #claude)
		equals: '~/.claude · Bedrock · no AWS profile · eu-central-1'.
	self assert: (aForm summaryOf: #model) equals: 'default model · Auto · English'.
	#(#'claude-model-opus' #'claude-context-extended' #'claude-effort-high' #'claude-mode-plan' #'claude-language-other')
		do: [ :anId | self click: anId in: aScripter ].
	GtLWorkbenchScripterExamples new
		type: 'German'
		into: #'claude-language-text'
		in: aScripter.
	aSettings := aRequest spec agentKind settings.
	self assert: aSettings model equals: 'opus'.
	self assert: aSettings contextSize equals: #extended.
	self assert: aSettings effort equals: 'high'.
	self assert: aSettings permissionMode equals: GtLClaudePermissionMode plan.
	self assert: aSettings language equals: 'German'.
	self
		assert: (aForm summaryOf: #model)
		equals: 'opus · 1M · high · Plan · German'.
	self assert: (self isShown: #'claude-language-text' in: aScripter).
	self assert: aForm isCreateEnabled.
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchRequestFormExamples >> formCreatesTheInstructionsPageAndOpensIt [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.14 the Instructions section names the page; Create page makes it from the text, the section then says where it is and which linked pages this image lacks, and Open page opens it'>
	| aRequest aScripter aForm |
	aRequest := self request.
	aScripter := self scripterOnFormOf: aRequest.
	aForm := (aScripter element query // GtLWorkSessionRequestElement) anyOne.
	self
		assert: (aForm summaryOf: #instructions)
		equals: 'page Agent Workbench session instructions (not created yet: the text is used) · links 2 pages'.
	self
		assert: (aScripter element query // #openInstructionsPage) anyOne visibility isGone.
	self click: #createInstructionsPage in: aScripter.
	self assert: aRequest instructionsPage exists.
	self
		assert: (aForm summaryOf: #instructions)
		equals: 'page Agent Workbench session instructions · links 2 pages'.
	self
		assert: (aForm instructionsField statusString
				endsWith: 'not found: Rules for Moldable Development for Glamorous Toolkit, Rules for styling replies').
	self
		assert: (aScripter element query // #instructions) anyOne parent visibility isGone.
	self click: #openInstructionsPage in: aScripter.
	self assert: aScripter element pages size equals: 2.
	self
		assert: (aScripter element pages last contentElement query // LePageToolElement) anyOne
				pageViewModel pageModel
		equals: aRequest instructionsPage page.
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchRequestFormExamples >> formListsTheKnownMcpServers [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.12 a client defines a known MCP server as a subclass with a fixed configuration: the form lists it with a checkbox, unticked until chosen; servers that exist for the examples are listed only on workbenches that name them'>
	| aFresh anExampleWorkbench aRequest aForm |
	aFresh := GtLWorkbenchExamples new memoryWorkbench.
	self assert: aFresh knownMcpServers isEmpty.
	anExampleWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	anExampleWorkbench system exampleFormChoiceClasses: {GtLExampleClientMcpServer}.
	self
		assert: (anExampleWorkbench knownMcpServers collect: [ :each | each name ]) asArray
		equals: #('docs-example').
	aRequest := GtLWorkbenchExamples new requestIn: anExampleWorkbench.
	aForm := GtLWorkSessionRequestElement new request: aRequest.
	aForm expandAllSections.
	self assert: (aForm query // #'mcp-server-docs-example') all size equals: 1.
	self assert: (aForm query // #'mcp-enable-docs-example') anyOne isChecked not.
	self assert: (aForm summaryOf: #mcp) equals: 'gtoolkit'.
	aRequest enableMcpServer: 'docs-example'.
	self
		assert: (aRequest mcpServers collect: [ :each | each key ]) asArray
		equals: #('mcp' 'docs-example').
	self
		assert: (((GtLWorkSessionRequestElement new
				request: (GtLWorkbenchExamples new requestIn: aFresh))
				expandAllSections;
				yourself) query // #'mcp-server-docs-example') all isEmpty.
	^ aRequest
]

{ #category : 'examples' }
GtLWorkbenchRequestFormExamples >> formSectionsExpandLikeTheMethodCoder [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.14 the New session form''s sections expand like the method coder: collapsed, the bar at the left and the summary; a click on the header opens the fields under the header and summary that stay; a click on the bar closes it'>
	| aRequest aScripter aForm aSection |
	aRequest := self request.
	aScripter := BlScripter new
			extent: 1600 @ 1800;
			model: aRequest workbench;
			element: (GtPager createWrappedOn: (GtInspectorTool forObject: aRequest));
			yourself.
	aScripter pulseUntilReady.
	aForm := (aScripter element query // GtLWorkSessionRequestElement) anyOne.
	aSection := (aScripter element query // #'section-image') anyOne.
	self assert: (aForm isSectionExpanded: #image) not.
	self
		assert: (aSection query // GtSourceCoderExpanderToggleId) all size
		equals: 1.
	self assert: (aSection query // #'summary-image') anyOne isVisibleInSpace.
	self assert: (aSection query // #headless) all isEmpty.
	self click: #'section-header-image' in: aScripter.
	self assert: (aForm isSectionExpanded: #image).
	self
		assert: (aSection query // #'section-header-image') anyOne isVisibleInSpace.
	self assert: (aSection query // #'summary-image') anyOne isVisibleInSpace.
	self assert: (aSection query // #headless) anyOne isVisibleInSpace.
	self
		assert: (aSection query // #'section-header-image') anyOne boundsInSpace bottom
				<= (aSection query // #headless) anyOne boundsInSpace top.
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Close the Image section with the bar at its left';
				// #'section-image';
				// GtSourceCoderExpanderToggleId ].
	aScripter pulseUntilReady.
	self assert: (aForm isSectionExpanded: #image) not.
	self assert: (aSection query // #headless) all isEmpty.
	self assert: (aForm isSectionExpanded: #agentFolder) not.
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchRequestFormExamples >> formSectionsSumUpTheirSettingsAndOpenOnAClick [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.14 the New session form shows the profiles on the left and its settings in sections that sum them up in one line; a click on a section opens its fields; the plan is one line, Inspect plan shows each step'>
	| aRequest aScripter aForm |
	aRequest := self request.
	aScripter := BlScripter new
			extent: 1600 @ 1800;
			model: aRequest workbench;
			element: (GtPager createWrappedOn: (GtInspectorTool forObject: aRequest));
			yourself.
	aScripter pulseUntilReady.
	aForm := (aScripter element query // GtLWorkSessionRequestElement) anyOne.
	self assert: (aForm isSectionExpanded: #image) not.
	self
		assert: (aForm summaryOf: #image)
		equals: 'Create a fake installation · GT window · control port allocated'.
	self assert: (aForm summaryOf: #agentFolder) equals: 'new folder'.
	self
		assert: (aForm summaryOf: #claude)
		equals: '~/.claude · Bedrock · no AWS profile · eu-central-1'.
	self assert: (aForm summaryOf: #model) equals: 'default model · Auto · English'.
	self
		assert: aForm planSummaryString
		equals: 'Create runs ' , aForm previewed steps size printString
				, ' steps, from Check the requested ports to Wait for the agent process; Inspect plan shows each one.'.
	self assert: (aScripter element query // #'section-content-image') all isEmpty.
	self click: #'section-header-image' in: aScripter.
	self assert: (aForm isSectionExpanded: #image).
	self click: #headless in: aScripter.
	self
		assert: (aForm summaryOf: #image)
		equals: 'Create a fake installation · headless · control port allocated'.
	self click: #'section-header-image' in: aScripter.
	self assert: (aForm isSectionExpanded: #image) not.
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchRequestFormExamples >> formSelectsTheMcpServersOfTheNewSession [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.12 the New session form selects which MCP servers the session gets, several and of any registered kind: it adds another server of the image and an HTTP server through the Add dropdown, takes an image server away from the agent and ticks a known server'>
	| aWorkbench aRequest aScripter aForm aWorkSession |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkbench system exampleFormChoiceClasses: {GtLExampleClientMcpServer}.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	aScripter := self scripterOnFormOf: aRequest.
	aForm := (aScripter element query // GtLWorkSessionRequestElement) anyOne.
	self addMcpServer: #image in: aScripter.
	self addMcpServer: #http in: aScripter.
	self
		type: 'docs'
		into: #'mcp-editor-name'
		in: aScripter.
	self
		type: 'https://docs.example.com/mcp'
		into: #'mcp-editor-url'
		in: aScripter.
	self
		type: 'Authorization=Bearer ${DOCS_TOKEN}'
		into: #'mcp-editor-headersText'
		in: aScripter.
	self click: #'mcp-editor-add' in: aScripter.
	self assert: (aScripter element query // #'mcp-editor') all isEmpty.
	self click: #'mcp-enable-mcp-2' in: aScripter.
	self click: #'mcp-enable-docs-example' in: aScripter.
	self
		assert: (aForm summaryOf: #mcp)
		equals: 'gtoolkit, docs (HTTP), docs-example (HTTP)'.
	self assert: (aScripter element query // #'mcp-remove-docs') all size equals: 1.
	self
		assert: (aScripter element query // #'mcp-remove-docs-example') all isEmpty.
	self assert: aForm problemTexts isEmpty.
	self click: #create in: aScripter.
	aWorkSession := aWorkbench workSessions anyOne.
	self
		assert: (aWorkSession spec mcpServers collect: [ :each | each key ]) asArray
		equals: #('docs' 'docs-example').
	self
		assert: (aWorkSession spec mcpServers first headers at: 'Authorization')
		equals: 'Bearer ${DOCS_TOKEN}'.
	self assert: aWorkSession spec disabledMcpServices equals: #('mcp-2').
	self
		assert: (aWorkSession offeredMcpServices collect: [ :each | each name ]) asArray
		equals: #('mcp').
	self
		assert: aWorkSession agent currentRun mcpServers serviceNames asArray
		equals: #('mcp' 'docs' 'docs-example').
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchRequestFormExamples >> imageServerPortsAreEditedInTheirMcpRows [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.12 every MCP server of the image has its port in its own row of the MCP servers section; the Image section keeps only the control port'>
	| aRequest aScripter aForm |
	aRequest := self request.
	aScripter := self scripterOnFormOf: aRequest.
	aForm := (aScripter element query // GtLWorkSessionRequestElement) anyOne.
	self
		assert: (aScripter element query // #'mcp-server-mcp' // #'mcp-port-mcp') all size
		equals: 1.
	self
		assert: (aScripter element query // #'section-image' // #controlPort) all size
		equals: 1.
	self
		assert: (aScripter element query // #'section-image' // #'mcp-port-mcp') all isEmpty.
	self
		type: '8321'
		into: #'mcp-port-mcp'
		in: aScripter.
	self assert: (aRequest explicitPortForService: 'mcp') equals: 8321.
	self
		type: '8322'
		into: #controlPort
		in: aScripter.
	self assert: (aRequest explicitPortForService: 'control') equals: 8322.
	self
		assert: (aForm summaryOf: #image)
		equals: 'Create a fake installation · GT window · control port 8322'.
	self assert: (aRequest spec serviceNamed: 'mcp') port equals: 8321.
	^ aScripter
]

{ #category : 'support' }
GtLWorkbenchRequestFormExamples >> isShown: anId in: aScripter [
	"Shown when the element is in the form and neither it nor any of its parents in the form is gone."

	| anElement |
	anElement := (aScripter element query // anId) all
			ifEmpty: [ ^ false ]
			ifNotEmpty: [ :theFound | theFound first ].
	^ (aScripter element query // GtLWorkSessionRequestElement) anyOne
		isShown: anElement
]

{ #category : 'examples' }
GtLWorkbenchRequestFormExamples >> mcpServersAreAddedAndRemovedBeforeCreate [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.12 the image servers are rows of the MCP servers section, added through its Add dropdown: the form lists the MCP servers the image starts; the user adds and removes entries; Create gives each one a port'>
	| aRequest aScripter aWorkSession |
	aRequest := self request.
	aScripter := self scripterOnFormOf: aRequest.
	self addMcpServer: #image in: aScripter.
	self addMcpServer: #image in: aScripter.
	self
		assert: (aRequest mcpServices collect: [ :each | each name ]) asArray
		equals: #('mcp' 'mcp-2' 'mcp-3').
	aScripter
		assertStep: [ :s | 
			s
				label: 'The new server has a port field';
				exists;
				id: #'mcp-port-mcp-3' ].
	self click: #'mcp-remove-mcp-2' in: aScripter.
	self
		assert: (aRequest mcpServices collect: [ :each | each name ]) asArray
		equals: #('mcp' 'mcp-3').
	self click: #create in: aScripter.
	aWorkSession := aRequest workbench workSessions anyOne.
	self
		assert: ((aWorkSession services collect: [ :each | each name ]) includes: 'mcp-3').
	self
		assert: (aWorkSession services detect: [ :each | each name = 'mcp-3' ]) port notNil.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchRequestFormExamples >> newSessionDropdownKeepsTheDraftAndItsSize [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.14 the New session dropdown is resizable and opens at the size it was given last; it edits the workbench''s draft request, kept until Create, so closing it loses nothing'>
	| aWorkbench aDraft aDropdown |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aDraft := aWorkbench newSessionDraft.
	aDraft title: 'Keep me'.
	self assert: aWorkbench newSessionDraft == aDraft.
	aWorkbench newSessionFormExtent: 700 @ 500.
	aDropdown := GtLWorkSessionRequestElement
			dropdownOn: aWorkbench newSessionDraft
			menu: BrMenuExplicit new.
	self assert: (aDropdown aptitude hasActor: BrGlamorousPopoverResizableAptitude).
	self assert: aDropdown constraints horizontal resizer size equals: 700.
	self assert: aDropdown constraints vertical resizer size equals: 500.
	self assert: (aDropdown query // #title) anyOne text asString equals: 'Keep me'.
	aWorkbench forgetNewSessionDraft: aDraft.
	self assert: aWorkbench newSessionDraft ~~ aDraft.
	^ aDropdown
]

{ #category : 'examples' }
GtLWorkbenchRequestFormExamples >> pastedIdContinuesAConversationTheListDoesNotHave [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-11.1 the Spotter of the conversations takes a pasted id: an id the last read does not list, such as one written since the Spotter opened, is looked up by its file name and offered as Continue <id>; choosing it shows its line with Clear and, through ACP, Keep the other transcripts; an id no transcript has, like a word no conversation matches, offers nothing and Enter chooses nothing'>
	| aResume aWorkbench aRequest aScripter aForm anId theScripting |
	aResume := GtLWorkbenchContinueConversationExamples new.
	aWorkbench := aResume acpWorkbench.
	aRequest := GtLWorkbenchAcpExamples new acpRequestIn: aWorkbench.
	theScripting := GtLWorkbenchScripterExamples new.
	aScripter := self scripterOnFormOf: aRequest.
	aForm := (aScripter element query // GtLWorkSessionRequestElement) anyOne.
	self click: #continueConversationSearch in: aScripter.
	self
		assert: (theScripting
				pulse: aScripter
				until: [ (theScripting spotterRowsIn: aScripter) notEmpty ]).
	anId := 'abcdef00-1111-2222-3333-444455556666'.
	aResume
		writeConversation: anId
		recordedIn: '/workbench/agents/gone-too'
		titled: 'Written since'
		into: aWorkbench agentHome / '.claude'.
	self
		assert: (aRequest continuableConversations conversations
				noneSatisfy: [ :each | each conversationId = anId ]).
	self
		assert: (theScripting
				search: anId
				inSpotterOf: aScripter
				until: [ :theRows | theRows size = 1 and: [ theRows first beginsWith: 'Continue ' , anId ] ]).
	self pressEnterIn: aScripter.
	self
		assert: (theScripting pulse: aScripter until: [ aRequest conversationToContinue notNil ]).
	self assert: aRequest conversationToContinue conversationId equals: anId.
	self assert: aRequest conversationToContinue title equals: 'Written since'.
	self
		assert: aForm conversationField conversationText
		equals: 'Continues Written since (' , anId
				, ') · folder /workbench/agents/gone-too (folder deleted)'.
	self assert: aForm conversationField isClearConversationShown.
	self assert: (self isShown: #keepOtherTranscripts in: aScripter).
	self click: #keepOtherTranscripts in: aScripter.
	self assert: aRequest keepsOriginalTranscript.
	self click: #clearConversation in: aScripter.
	self click: #continueConversationSearch in: aScripter.
	self
		assert: (theScripting
				pulse: aScripter
				until: [ (theScripting spotterRowsIn: aScripter) notEmpty ]).
	self
		assert: (theScripting
				search: 'abcdef00-9999-2222-3333-444455556666'
				inSpotterOf: aScripter
				until: [ :theRows | theRows isEmpty ]).
	self pressEnterIn: aScripter.
	aScripter pulseUntilReady.
	self assert: aRequest conversationToContinue isNil.
	self assert: aForm isCreateEnabled.
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchRequestFormExamples >> portCaptionsNameTheRangeOfTheirKind [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.12 the New session form says which range an empty port is taken from: the control port from the control range, an MCP server of the image from the MCP range, as the settings have them now'>
	| aRequest aScripter |
	aRequest := self request.
	aRequest workbench settings at: #controlPortRange put: #(9310 9319).
	aScripter := self scripterOnFormOf: aRequest.
	self
		assert: (aScripter element query // #'section-image' // #controlPortCaption) anyOne text
				asString
		equals: 'Control port  empty: from 9310-9319'.
	self
		assert: (aScripter element query // #'mcp-server-mcp' // #'mcp-port-range-mcp') anyOne
				text asString
		equals: '(empty: from 8300-8349)'.
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'support' }
GtLWorkbenchRequestFormExamples >> pressEnterIn: aScripter [
	self pressKey: BlKeyboardKey return in: aScripter
]

{ #category : 'support' }
GtLWorkbenchRequestFormExamples >> pressKey: aKey in: aScripter [
	aScripter
		keyPressStep: [ :s | 
			s
				label: 'Press ' , aKey name;
				key: aKey ].
	aScripter pulseUntilReady
]

{ #category : 'examples' }
GtLWorkbenchRequestFormExamples >> profileStaysTheStartingPointAndSaysWhatChanged [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.8 the New session form keeps the chosen profile as the starting point: once the agent, how it runs or the image differs from what the profile names, the profile''s entry says Starting point · changed: and what changed, and the inspector title says it too; the other fields stay as they are'>
	| aRequest aScripter aForm theNotes |
	aRequest := self request.
	aScripter := GtLWorkbenchScripterExamples new
			scripterOn: (GtLWorkSessionRequestElement new request: aRequest)
			model: aRequest.
	aForm := (aScripter element query // GtLWorkSessionRequestElement) anyOne.
	self assert: aRequest profileChangesText equals: ''.
	self
		assert: ((aScripter element query // #'profile-changes') all
				allSatisfy: [ :each | each visibility isGone ]).
	aRequest useAgentKindChoice: #codex.
	aForm refresh.
	aScripter pulseUntilReady.
	self assert: aRequest changesFromProfile equals: #('Codex').
	theNotes := (aScripter element query // #'profile-changes') all
			reject: [ :each | each visibility isGone ].
	self assert: theNotes size equals: 1.
	self
		assert: theNotes first text asString
		equals: 'Starting point · changed: Codex · choose it again to start from it'.
	self assert: aForm activatedProfileName equals: aRequest profile name.
	self assert: (aRequest printString endsWith: ' (changed: Codex)').
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'support' }
GtLWorkbenchRequestFormExamples >> request [
	^ GtLWorkbenchExamples new requestIn: GtLWorkbenchExamples new memoryWorkbench
]

{ #category : 'support' }
GtLWorkbenchRequestFormExamples >> scripterOnFormOf: aRequest [
	"Tall enough that the whole form is visible without scrolling, with all its sections open (the Claude one included)."

	| aScripter |
	aScripter := BlScripter new
			extent: 1600 @ 3200;
			model: aRequest workbench;
			element: (GtPager createWrappedOn: (GtInspectorTool forObject: aRequest));
			yourself.
	aScripter pulseUntilReady.
	(aScripter element query // GtLWorkSessionRequestElement) anyOne
		expandAllSections.
	aScripter pulseUntilReady.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchRequestFormExamples >> skillFoldersAreChosenInTheForm [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-6.1 the form shows the configuration parts and takes skill folders as explicit paths; Create copies them into .claude/skills'>
	| aRequest aScripter aSkill aWorkSession |
	aRequest := self request.
	aSkill := aRequest workbench layout root fileSystem / 'sources' / 'gt-examples'.
	(aSkill / 'SKILL.md') ensureCreateFile
		writeStreamDo: [ :aStream | aStream nextPutAll: '# Run the examples' ].
	aScripter := self scripterOnFormOf: aRequest.
	self click: #skillFolders in: aScripter.
	aScripter
		typeStep: [ :s | 
			s
				label: 'Type the skill folder';
				text: aSkill fullName ].
	aScripter pulseUntilReady.
	self assert: aRequest skillSources asArray equals: {aSkill fullName}.
	self
		assert: ((aScripter element query // GtLConfigurationPartsFieldElement) anyOne partsText
				includesSubstring: 'Skills (gt-examples)').
	self click: #create in: aScripter.
	aWorkSession := aRequest workbench workSessions anyOne.
	self
		assert: (aWorkSession agentFolder directory / '.claude' / 'skills' / 'gt-examples'
				/ 'SKILL.md') exists.
	^ aScripter
]

{ #category : 'private' }
GtLWorkbenchRequestFormExamples >> type: aString into: anId in: aScripter [
	self click: anId in: aScripter.
	aScripter
		typeStep: [ :s | 
			s
				label: 'Type into ' , anId;
				text: aString ].
	aScripter pulseUntilReady
]

{ #category : 'examples' }
GtLWorkbenchRequestFormExamples >> windowChoiceSetsTheVmAndTheWorldsAndSaysWhatEachDoes [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.8 the form has one Window choice of three: A GT window (interactive VM, one marked world), No window (open one later) (interactive VM, no world) and Headless (never a window); its caption says what each one does, choosing Claude through ACP keeps the choice, and an older combination shows the closest choice'>
	| aRequest aScripter aForm anOlder |
	aRequest := self request.
	aScripter := self scripterOnFormOf: aRequest.
	aForm := (aScripter element query // GtLWorkSessionRequestElement) anyOne.
	self assert: aForm imageField windowChoice equals: #gtWindow.
	self
		assert: aForm imageField windowCaptionText
		equals: 'The image opens one GT window, marked with the session''s title and colour.'.
	self click: #windowLater in: aScripter.
	self assert: aRequest spec vmMode equals: #interactive.
	self assert: aRequest spec initialWorlds equals: #none.
	self
		assert: (aForm imageField windowCaptionText
				includesSubstring: 'Open a GT window opens one when you need it').
	self
		assert: ((aForm summaryOf: #image)
				includesSubstring: 'no window yet (Open a GT window later)').
	self click: #'run-mode-acp' in: aScripter.
	self assert: aForm imageField windowChoice equals: #windowLater.
	self click: #headless in: aScripter.
	self assert: aRequest spec vmMode equals: #headless.
	self assert: aRequest spec initialWorlds equals: #none.
	self
		assert: (aForm imageField windowCaptionText includesSubstring: 'Start with a GT window').
	self click: #gtWindow in: aScripter.
	self assert: aRequest spec vmMode equals: #interactive.
	self assert: aRequest spec initialWorlds equals: #oneMarkedWorld.
	anOlder := self request.
	anOlder
		vmMode: #headless;
		initialWorlds: #oneMarkedWorld.
	self assert: anOlder windowChoice equals: GtLWindowChoice headless.
	self
		assert: ((self scripterOnFormOf: anOlder) element query // GtLWorkSessionRequestElement)
				anyOne imageField windowChoice
		equals: #headless.
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]
