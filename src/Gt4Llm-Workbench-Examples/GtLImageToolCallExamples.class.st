"
I test how a tool call in the agent's transcript links to the call that the agent image's MCP server ran ({{gtClass:GtLImageToolCall}}).

A work session of the example workbench gets a transcript with one call to the agent image's MCP server and one built-in Bash call ({{gtMethod:GtLImageToolCallExamples>>#workSessionWithAnImageToolCall}}). The fake host of the example workbench plays the agent image. It answers the look-up with a local stand-in for the remote object: the executed tool call of a real {{gtClass:GtLMcpServer}} ({{gtClass:GtLExecutedToolCalls}}). So no image or process runs.

They cover:
- finding the call: by its tool use id, or else by its tool, arguments and time; its tool message opens, also for a failed call ({{gtMethod:GtLImageToolCallExamples>>#imageToolCallOpensTheRemoteObject}})
- why a call cannot be found: it is a built-in tool, the image is not running or does not respond ({{gtMethod:GtLImageToolCallExamples>>#imageToolCallSaysWhyItCannotBeFound}}), the call is of an earlier run of the image, or one the image did not keep
- MCP tools whose server name has underscores or dots ({{gtMethod:GtLImageToolCallExamples>>#toolNamesWithUnderscoresKeepTheirServer}})
- where the link opens: the Chat's inspect button, the Timeline, the overview, and the ACP tool call of an ACP run ({{gtMethod:GtLImageToolCallExamples>>#toolCallOpensItsImageToolCallFromEveryView}})

{{gtExample:GtLImageToolCallExamples>>#imageToolCallSaysWhyItCannotBeFound|codeExpanded=false|previewExpanded=true|previewHeight=250}}
"
Class {
	#name : 'GtLImageToolCallExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-Agent',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Agent'
}

{ #category : 'examples' }
GtLImageToolCallExamples >> aCallOnALeftBranchOpensItsImageToolCall [
	"A call of the agent image that a rewind left is in the Chat with Left branches; its In the image button finds it there, by its tool use id, as it finds a call of the latest branch."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.14 the tool calls of the chat of a work session''s transcript can be looked up in its agent image, those of its MCP server'>
	<return: #GtLImageToolCall>
	| aChats aFixtures aWorkSession aChat anImageToolCall |
	aChats := GtLWorkSessionChatExamples new.
	aFixtures := aChats fixtures.
	aWorkSession := aChats
			workSessionWithRecords: {aFixtures
						record: 'user'
						uuid: 'u1'
						parent: nil
						message: 'Evaluate 3 + 4.'.
					(aFixtures
						record: 'assistant'
						uuid: 'a1'
						parent: 'u1'
						message: nil)
						at: 'message'
							put: (aFixtures
									assistantMessage: 'm1'
									blocks: {aFixtures toolUse: 'toolu_left' name: 'mcp__gtoolkit__smalltalkCodeEvaluation'});
						yourself.
					aFixtures
						record: 'user'
						uuid: 'r1'
						parent: 'a1'
						message: {aFixtures toolResult: 'toolu_left'}.
					aFixtures
						record: 'user'
						uuid: 'u2'
						parent: nil
						message: 'Asked again.'.
					(aFixtures
						record: 'assistant'
						uuid: 'a2'
						parent: 'u2'
						message: nil)
						at: 'message'
							put: (aFixtures assistantMessage: 'm2' blocks: {aFixtures text: 'Second answer.'});
						yourself}.
	aChat := aWorkSession sessionChat.
	self assert: aChat toolCalls isEmpty.
	self
		assert: ((aChat withLeftBranches: true) toolCalls collect: [ :each | each toolUseId ])
				asArray
		equals: #('toolu_left').
	anImageToolCall := aChat run imageToolCallOfId: 'toolu_left'.
	self assert: anImageToolCall notNil.
	self assert: anImageToolCall toolCall toolUseId equals: 'toolu_left'.
	^ anImageToolCall
]

{ #category : 'examples' }
GtLImageToolCallExamples >> acpImageToolCallOpensTheAcpToolCall [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.14 a tool call of an ACP run also opens the ACP tool call of the agent image''s driver; an agent image whose driver cannot look it up says so'>
	| theAcpExamples aWorkSession aTranscript aToolCall anImageToolCall anAcpToolCall aScripter |
	theAcpExamples := GtLWorkbenchAcpExamples new.
	aWorkSession := theAcpExamples acpLaunchCapturesTheIdentity.
	aTranscript := aWorkSession agent currentConversation transcriptFile.
	aTranscript parent ensureCreateDirectory.
	aTranscript
		writeStreamDo: [ :aStream | 
			(self transcriptLinesFrom: aWorkSession agent currentRun startedAt + 2 seconds)
				do: [ :each | 
					aStream
						nextPutAll: each;
						lf ] ].
	aWorkSession workbench monitor tick.
	aToolCall := aWorkSession toolCalls first.
	anImageToolCall := aWorkSession imageToolCallFor: aToolCall.
	self assert: anImageToolCall hasAcpToolCall.
	self
		assert: anImageToolCall acpToolCallSource
		equals: 'GtLAcpSessionDriver current toolCallWithId: ''' , self toolUseId , ''' of: '''
				, aWorkSession agent currentRun launchId , ''''.
	aScripter := self scripterOn: anImageToolCall.
	GtLWorkbenchScripterExamples new click: #'image-tool-call-acp' in: aScripter.
	self assert: aScripter element pages size equals: 2.
	anAcpToolCall := self objectOfTheLastPageIn: aScripter.
	self assert: anAcpToolCall class equals: GtLACPToolCall.
	self assert: anAcpToolCall id equals: self toolUseId.
	self assert: anImageToolCall acpProblem isNil.
	(theAcpExamples acpImageOf: aWorkSession workbench)
		failToolCallsWith: 'the ACP session of the run has ended'.
	anImageToolCall
		acpToolCallThen: [ :anObject | self assert: anObject == anImageToolCall ].
	self
		assert: (anImageToolCall acpProblem
				beginsWith: 'the look-up of the ACP tool call failed: ').
	self
		assert: (anImageToolCall acpProblem
				includesSubstring: 'the ACP session of the run has ended').
	self
		assert: (GtLWorkbenchExamples new createdWorkSession spec runMode
				acpToolCallSourceFor: self toolUseId
				in: nil) isNil.
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples' }
GtLImageToolCallExamples >> anImageToolCallKeepsNoChatOfAnEarlierConversation [
	"The In the image button of a call of the agent image's MCP server keeps only that call, and the agent image's call is made when it is asked for (GtLWorkSession>>#imageToolCallFor:): after /clear, nothing of the work session keeps the chat of the conversation before, whose rows had the button; and the call of a chat made again is that chat's."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-7.4 only the current conversation''s chat is kept: a view of a tool call keeps no chat of an earlier conversation'>
	<return: #GtLWorkSession>
	| aWorkSession aChat aToolCall theChats aTranscript |
	aWorkSession := self workSessionWithAnImageToolCall.
	aChat := aWorkSession sessionChat.
	aToolCall := aWorkSession toolCalls first.
	self assert: (aChat run extrasOfToolCall: aToolCall) size equals: 1.
	self assert: (aWorkSession imageToolCallFor: aToolCall) toolCall == aToolCall.
	self
		assert: (aWorkSession imageToolCallFor: aToolCall)
				~~ (aWorkSession imageToolCallFor: aToolCall).
	aTranscript := aWorkSession agent currentConversation transcript.
	theChats := WeakArray with: aChat.
	aChat := nil.
	aToolCall := nil.
	GtLWorkSessionChatExamples new clear: aWorkSession named: 'after-clear'.
	self assert: aTranscript keepsChat not.
	Smalltalk garbageCollect.
	self assert: (theChats at: 1) isNil.
	^ aWorkSession
]

{ #category : 'fixtures' }
GtLImageToolCallExamples >> answerAsTheImageIn: aWorkSession with: anExecutedToolCall [
	"The fake image finds anExecutedToolCall, or nothing, and answers what the source then asks of it. A remote image answers a PharoLink proxy instead of an object."

	aWorkSession system host processes
		answer: [ :aSource | anExecutedToolCall ifNotNil: [ self answerOf: aSource for: anExecutedToolCall ] ]
		toEvaluationsIncluding: 'detectId:'
]

{ #category : 'fixtures' }
GtLImageToolCallExamples >> answerOf: aSource for: anExecutedToolCall [
	"Evaluates, as the image would, the message the look-up source sends to the call it found, so that the examples check the source itself."

	| aMarker aMessage |
	aMarker := 'ifNotNil: [ :aCall |'.
	(aSource includesSubstring: aMarker) ifFalse: [ ^ anExecutedToolCall ].
	aMessage := ((aSource splitOn: aMarker) last copyWithout: $]) trimBoth.
	^ (Smalltalk compiler evaluate: '[ :aCall | ' , aMessage , ' ]')
		value: anExecutedToolCall
]

{ #category : 'fixtures' }
GtLImageToolCallExamples >> assertNoRenderingErrorsIn: aScripter [
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter
]

{ #category : 'fixtures' }
GtLImageToolCallExamples >> chatToolCallOf: aDictionary at: aDateAndTime [
	"The tool call of a chat of one turn whose agent called, at aDateAndTime, the tool aDictionary gives (its name, its id when it has one, its input)."

	| theRecords aBlock theLines |
	theRecords := GtLClaudeTranscriptRecords new.
	aBlock := Dictionary new.
	aBlock
		at: 'type' put: 'tool_use';
		at: 'input' put: Dictionary new.
	aDictionary keysAndValuesDo: [ :aKey :aValue | aBlock at: aKey put: aValue ].
	theLines := {theRecords user: 'Call a tool' at: aDateAndTime}
			, (theRecords
					assistant: 'm1'
					content: {aBlock}
					context: 1000
					output: 10
					at: aDateAndTime).
	^ (GtLSessionChatFixtures new
		chatOfRecords: (theLines collect: [ :each | STONJSON fromString: each ]))
		toolCalls first
]

{ #category : 'examples' }
GtLImageToolCallExamples >> chatToolCallOffersTheImageToolCall [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.14 in the Chat, a tool call of the agent image''s MCP server has a small inspect button that opens its link to the image; a built-in tool has none, and a click on the row still opens the tool call'>
	| aWorkSession aScripter aViews aTurn theRows anImageToolCall |
	aViews := GtLWorkSessionViewsExamples new.
	aWorkSession := self workSessionWithAnImageToolCall.
	self answerAsTheImageIn: aWorkSession with: nil.
	aScripter := aViews scripterOn: aWorkSession tab: 'Chat'.
	aTurn := (aViews turnElementsIn: (aViews liveChatIn: aScripter)) first.
	aViews expandWorkOf: aTurn in: aScripter.
	theRows := (aTurn query // #'session-chat-tool-call') all.
	self assert: theRows size equals: 2.
	self assert: (theRows first query // #'tool-call-in-image') all size equals: 1.
	self assert: (theRows second query // #'tool-call-in-image') all isEmpty.
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Inspect the gtoolkit call in the agent image';
				onChildFromBlock: [ :anElement | (theRows first query // #'tool-call-in-image') anyOne ] ].
	aScripter pulseUntilReady.
	self assert: aScripter element pages size equals: 2.
	anImageToolCall := self objectOfTheLastPageIn: aScripter.
	self assert: anImageToolCall class equals: GtLImageToolCall.
	self assert: anImageToolCall toolCall == aWorkSession toolCalls first.
	self assert: anImageToolCall evaluation notNil.
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Open the Bash call';
				onChildFromBlock: [ :anElement | theRows second ] ].
	aScripter pulseUntilReady.
	self assert: aScripter element pages size equals: 2.
	self
		assert: (self objectOfTheLastPageIn: aScripter)
		equals: aWorkSession toolCalls second.
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'fixtures' }
GtLImageToolCallExamples >> executedToolCallFor: aToolCall [
	"A local stand-in for the remote object: the agent image's executed tool call of the agent's call, a tool call of the chat."

	| aServer |
	aServer := GtLMcpServer new
			port: 8300;
			yourself.
	(aServer
		addToolMessageForCall: (GtLFunctionToolCall new
				id: aToolCall toolUseId;
				name: aToolCall toolName;
				rawArguments: aToolCall input))
		createdAt: aToolCall time;
		output: (GtLWrappedObjectModel new model: 7).
	^ (GtLExecutedToolCalls servers: {8300 -> aServer}) withId: aToolCall toolUseId
]

{ #category : 'examples' }
GtLImageToolCallExamples >> imageToolCallLookedUpWithoutItsIdSaysWhy [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.14 a tool call the agent image finds by its tool, arguments and time says why: the image has no call with its tool use id, or the transcript has none; one it does not find says what was looked for'>
	| aWorkSession aToolCall aServer anExecuted anImageToolCall aCallWithoutId |
	aWorkSession := self workSessionWithAnImageToolCall.
	aToolCall := aWorkSession toolCalls first.
	aServer := GtLMcpServer new
			port: 8300;
			yourself.
	(aServer
		addToolMessageForCall: (GtLFunctionToolCall new
				name: aToolCall toolName;
				rawArguments: aToolCall input asDictionary))
		createdAt: aToolCall time;
		output: (GtLWrappedObjectModel new model: 7).
	anExecuted := (GtLExecutedToolCalls servers: {8300 -> aServer})
			detectId: aToolCall toolUseId
			name: aToolCall toolName
			arguments: (STONJSON toString: aToolCall input)
			from: aToolCall time
			to: aToolCall endTime.
	self assert: anExecuted matchedBy equals: #nameArgumentsAndTime.
	self answerAsTheImageIn: aWorkSession with: anExecuted.
	anImageToolCall := (aWorkSession imageToolCallFor: aToolCall) lookedUp.
	self assert: anImageToolCall state equals: #available.
	self
		assert: anImageToolCall reason
		equals: 'found by the tool name, the arguments and the time (no call in the agent image has its tool use id)'.
	aCallWithoutId := self
			chatToolCallOf: (Dictionary new
					at: 'name' put: 'mcp__gtoolkit__smalltalkCodeEvaluation';
					at: 'input' put: aToolCall input;
					yourself)
			at: aToolCall time.
	self
		assert: (aWorkSession imageToolCallFor: aCallWithoutId) lookedUp reason
		equals: 'found by the tool name, the arguments and the time (the transcript has no tool use id for it)'.
	self answerAsTheImageIn: aWorkSession with: nil.
	self
		assert: (aWorkSession imageToolCallFor: aCallWithoutId) refresh reason
		equals: 'the transcript has no tool use id for the call, and the MCP servers of the agent image have no call of the same tool with the same arguments at that time'.
	^ anImageToolCall
]

{ #category : 'examples' }
GtLImageToolCallExamples >> imageToolCallOfAFailedCallShowsItsErrorAndOpensItsToolMessage [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.14 a tool call that failed in the agent image shows its outcome and error on the page of the link, and Inspect opens the tool message the MCP server kept for the failed call'>
	| aWorkSession aSessionExamples aServer aMessage anExecuted anImageToolCall theValues aScripter |
	aWorkSession := self workSessionWithAnImageToolCall.
	aSessionExamples := GtLAgentImagePackageExamples new.
	aServer := aSessionExamples mcpServerWithHistory.
	aMessage := aServer historySnapshot last.
	aServer privateAddErrorRecord: (aSessionExamples newerErrorRecordOf: aMessage).
	anExecuted := (GtLExecutedToolCalls servers: {8300 -> aServer})
			withId: aMessage toolCall id.
	self answerAsTheImageIn: aWorkSession with: anExecuted.
	anImageToolCall := (aWorkSession imageToolCallFor: aWorkSession toolCalls first)
			lookedUp.
	self assert: anImageToolCall state equals: #available.
	theValues := self valuesOfTheRowsOf: anImageToolCall.
	self assert: (theValues at: 'Outcome') equals: 'failed'.
	self assert: ((theValues at: 'Error') includesSubstring: 'ZeroDivide').
	aScripter := self scripterOn: anImageToolCall.
	GtLWorkbenchScripterExamples new
		click: #'image-tool-call-inspect'
		in: aScripter.
	self assert: aScripter element pages size equals: 2.
	self assert: (self objectOfTheLastPageIn: aScripter) == aMessage.
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples' }
GtLImageToolCallExamples >> imageToolCallOpensTheRemoteObject [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.14 an agent''s tool call links to the tool message (a GtLToolMessage) the agent image''s MCP server keeps for it, found by the tool use id; Inspect opens that tool message itself as a remote object, after the page with what only the workbench knows (port, match, outcome), fetched only on request and kept only while that image process runs'>
	| aWorkSession aToolCall anExecuted anImageToolCall aScripter theValues |
	aWorkSession := self workSessionWithAnImageToolCall.
	aToolCall := aWorkSession toolCalls first.
	anExecuted := self executedToolCallFor: aToolCall.
	self answerAsTheImageIn: aWorkSession with: anExecuted.
	anImageToolCall := (aWorkSession imageToolCallFor: aToolCall) lookedUp.
	self assert: anImageToolCall toolCall == aToolCall.
	self assert: aToolCall imageToolCall toolCall == aToolCall.
	self assert: anImageToolCall state equals: #available.
	self assert: anImageToolCall reason equals: 'found by the tool use id'.
	self assert: (anImageToolCall facts at: 'port') equals: 8300.
	self
		assert: anImageToolCall vmSessionId
		equals: aWorkSession imageController controlChannel remoteVmSessionId.
	self
		assert: (anImageToolCall evaluation source
				includesSubstring: 'detectId: ''' , self toolUseId , ''' name: ''smalltalkCodeEvaluation''').
	theValues := self valuesOfTheRowsOf: anImageToolCall.
	self assert: (theValues at: 'Port') equals: '8300'.
	self assert: (theValues at: 'Matched by') equals: 'the tool use id'.
	self assert: (theValues at: 'Outcome') equals: 'done'.
	self assert: (theValues includesKey: 'Error') not.
	self assert: anImageToolCall remoteObject isNil.
	aScripter := self scripterOn: anImageToolCall.
	GtLWorkbenchScripterExamples new
		click: #'image-tool-call-inspect'
		in: aScripter.
	self assert: aScripter element pages size equals: 2.
	self assert: (self objectOfTheLastPageIn: aScripter) == anExecuted toolMessage.
	self assert: anImageToolCall remoteObject class equals: GtLToolMessage.
	self assertNoRenderingErrorsIn: aScripter.
	aWorkSession imageController replaceChannelWith: nil.
	self assert: anImageToolCall state equals: #unknown.
	self
		assert: anImageToolCall reason
		equals: 'the image process changed since the last look-up: refresh to look again'.
	^ aScripter
]

{ #category : 'examples' }
GtLImageToolCallExamples >> imageToolCallSaysWhyItCannotBeFound [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.14 a tool call that cannot be inspected in the agent image says why: a built-in tool, an image that is not running or does not respond, a call of an earlier run of the image, or a call the image has not kept'>
	| aWorkSession theCalls aBash anImageToolCall anEarlierCall theResilience |
	aWorkSession := self workSessionWithAnImageToolCall.
	theCalls := aWorkSession toolCalls.
	aBash := (aWorkSession imageToolCallFor: theCalls second) lookedUp.
	self assert: aBash state equals: #notServedByTheImage.
	self
		assert: aBash reason
		equals: 'Bash is a tool of the agent itself, not of an MCP server'.
	aBash remoteObjectThen: [ :anObject | self assert: anObject == aBash ].
	self assert: aBash evaluation isNil.
	self answerAsTheImageIn: aWorkSession with: nil.
	anImageToolCall := (aWorkSession imageToolCallFor: theCalls first) lookedUp.
	self assert: anImageToolCall state equals: #notFound.
	self
		assert: anImageToolCall reason
		equals: 'the MCP servers of the agent image have no call with this tool use id, nor one of the same tool with the same arguments at that time'.
	self
		assert: (anImageToolCall evaluation source
				beginsWith: '(GtLExecutedToolCalls inImage detectId: ''' , self toolUseId).
	self
		assert: (Smalltalk compiler evaluate: anImageToolCall evaluation source) isNil.
	anEarlierCall := self
			chatToolCallOf: (Dictionary new
					at: 'id' put: 'toolu_bdrk_00Earlier';
					at: 'name' put: 'mcp__gtoolkit__smalltalkCodeEvaluation';
					at: 'input' put: Dictionary new;
					yourself)
			at: aWorkSession imageController imageProcess startedAt - 1 hour.
	self
		assert: (aWorkSession imageToolCallFor: anEarlierCall) lookedUp reason
		equals: 'the call ran in an earlier run of the image: an MCP server keeps only the calls of its own run'.
	aWorkSession imageController replaceChannelWith: nil.
	self assert: anImageToolCall lookedUp state equals: #failed.
	self
		assert: anImageToolCall reason
		equals: 'no control channel: the image is not running'.
	theResilience := GtLWorkbenchResilienceExamples new.
	theResilience
		write: (theResilience
				pulseOf: aWorkSession
				writtenAgo: 3 minutes
				levelsAgo: 0 seconds)
		for: aWorkSession.
	aWorkSession workbench monitor probe: aWorkSession.
	self assert: aWorkSession status state equals: GtLWorkSessionState unresponsive.
	self assert: anImageToolCall lookedUp state equals: #failed.
	self assert: (anImageToolCall reason beginsWith: 'the image does not respond').
	^ anImageToolCall
]

{ #category : 'fixtures' }
GtLImageToolCallExamples >> objectOfTheLastPageIn: aScripter [
	^ (aScripter element pages last contentElement query // GtInspector) anyOne
		objectHolder object
]

{ #category : 'fixtures' }
GtLImageToolCallExamples >> scripterOn: anObject [
	| aScripter |
	aScripter := BlScripter new
			extent: 1200 @ 700;
			model: anObject;
			element: (GtPager createWrappedOn: anObject gtDefaultInspectorTool);
			yourself.
	aScripter pulseUntilReady.
	^ aScripter
]

{ #category : 'examples' }
GtLImageToolCallExamples >> toolCallOpensItsImageToolCallFromEveryView [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.14 wherever a tool call of a work session opens (the Chat, the Timeline, the cards and the overview), it is the chat''s call, with the In the agent image view and the Inspect in the agent image action'>
	| aWorkSession aToolCall theBarObjects aScripter anImageToolCall |
	aWorkSession := self workSessionWithAnImageToolCall.
	self answerAsTheImageIn: aWorkSession with: nil.
	aToolCall := aWorkSession toolCalls first.
	theBarObjects := (GtLWorkSessionTimeline of: aWorkSession) lanes
			flatCollect: [ :each | each bars collect: [ :aBar | aBar object ] ].
	self assert: (theBarObjects anySatisfy: [ :each | each == aToolCall ]).
	self
		assert: (aWorkSession sessionChat run toolCallToOpen: aToolCall) == aToolCall.
	self
		assert: ((aWorkSession activityOverviewRows
				detect: [ :each | each label = 'Tool calls' ]) object value
				includes: aToolCall).
	aScripter := self scripterOn: aToolCall.
	self
		assert: ((GtLWorkSessionViewsExamples new tabLabelsOfTheLastPageIn: aScripter)
				includes: 'In the agent image').
	GtLWorkbenchScripterExamples new
		click: #'tool-call-inspect-in-image'
		in: aScripter.
	self assert: aScripter element pages size equals: 2.
	anImageToolCall := self objectOfTheLastPageIn: aScripter.
	self assert: anImageToolCall toolCall == aToolCall.
	self assert: anImageToolCall state equals: #notFound.
	self
		assert: ((aWorkSession toolCalls second gtViewsInContext: GtPhlowContext new)
				noneSatisfy: [ :each | each title = 'In the agent image' ]).
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples' }
GtLImageToolCallExamples >> toolNamesWithUnderscoresKeepTheirServer [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.14 an MCP tool keeps its server when the server name has underscores, and it is matched to the work session''s MCP server by the tool prefix Claude Code builds from the server name'>
	| aWorkSession aDocsTool anImageTool |
	aWorkSession := self workSessionWithAnImageToolCall.
	aWorkSession spec agent
		mcpServers: {GtLHttpMcpServer new
					name: 'docs.example';
					url: 'https://docs.example.com/mcp';
					yourself}.
	aDocsTool := self
			chatToolCallOf: (Dictionary new
					at: 'id' put: 'toolu_bdrk_05Docs';
					at: 'name' put: 'mcp__docs_example__search_pages';
					yourself)
			at: aWorkSession now.
	self assert: aDocsTool serverName equals: 'docs_example'.
	self assert: aDocsTool toolName equals: 'search_pages'.
	self assert: aDocsTool displayName equals: 'docs_example: search_pages'.
	self assert: aDocsTool toolKind equals: 'docs_example'.
	self
		assert: (aWorkSession mcpServerOfCall: aDocsTool) name
		equals: 'docs.example'.
	self assert: (aWorkSession isServedByTheAgentImage: aDocsTool) not.
	self
		assert: (aWorkSession imageToolCallFor: aDocsTool) reason
		equals: 'mcp__docs_example__search_pages is a tool of docs.example (HTTP), which the agent image does not serve'.
	anImageTool := self
			chatToolCallOf: (Dictionary new
					at: 'name' put: 'mcp__gt_image__smalltalkCodeEvaluation';
					yourself)
			at: aWorkSession now.
	self assert: anImageTool serverName equals: 'gt_image'.
	self
		assert: anImageTool displayName
		equals: 'gt_image: smalltalkCodeEvaluation'.
	self assert: (aWorkSession mcpServerOfCall: anImageTool) isNil.
	self
		assert: (aWorkSession imageToolCallFor: anImageTool) reason
		equals: 'no MCP server of this work session is named gt_image'.
	self
		assert: (aWorkSession mcpServerOfCall: aWorkSession toolCalls first)
				isServedByTheAgentImage.
	self
		assert: (GtLSessionChatToolCall displayNameOf: 'mcp__solo')
		equals: 'mcp__solo'.
	^ aDocsTool
]

{ #category : 'fixtures' }
GtLImageToolCallExamples >> toolUseId [
	^ 'toolu_bdrk_01Image'
]

{ #category : 'fixtures' }
GtLImageToolCallExamples >> transcriptLinesFrom: aDateAndTime [
	"One turn as Claude Code writes it: a call of the agent image's gtoolkit MCP server, then a built-in Bash call, then the answer."

	| theViews at |
	theViews := GtLWorkSessionViewsExamples new.
	at := [ :aSecond | aDateAndTime + aSecond seconds ].
	^ Array
		streamContents: [ :aStream | 
			aStream
				nextPut: (theViews records
						user: 'Evaluate 3 + 4 in the agent image, then list the files.'
						at: (at value: 0));
				nextPutAll: (theViews records
						assistant: 'm1'
						content: {theViews records
									tool: 'mcp__gtoolkit__smalltalkCodeEvaluation'
									id: self toolUseId
									input: {'code' -> '3 + 4'} asOrderedDictionary}
						context: 16000
						output: 40
						at: (at value: 2));
				nextPut: (theViews records
						result: self toolUseId
						content: {theViews records text: '7'}
						failed: false
						at: (at value: 3));
				nextPutAll: (theViews records
						assistant: 'm2'
						content: {theViews records
									tool: 'Bash'
									id: 'toolu_bdrk_02Bash'
									input: {'command' -> 'ls'.
											'description' -> 'List the files'} asOrderedDictionary}
						context: 16100
						output: 30
						at: (at value: 4));
				nextPut: (theViews records
						result: 'toolu_bdrk_02Bash'
						content: 'README.md'
						failed: false
						at: (at value: 5));
				nextPutAll: (theViews records
						assistant: 'm3'
						content: {theViews records text: 'It answers 7; the folder has README.md.'}
						context: 16200
						output: 20
						at: (at value: 6)) ]
]

{ #category : 'fixtures' }
GtLImageToolCallExamples >> valuesOfTheRowsOf: anImageToolCall [
	^ (anImageToolCall rows collect: [ :each | each first -> each second ])
		asDictionary
]

{ #category : 'examples' }
GtLImageToolCallExamples >> workSessionWithAnImageToolCall [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.14 the tool calls of the chat of a work session''s transcript can be looked up in its agent image, those of its MCP server'>
	| aWorkSession aTranscript theCalls |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aTranscript := GtLWorkSessionViewsExamples new
			write: (self transcriptLinesFrom: aWorkSession agent currentRun startedAt + 2 seconds)
			intoTranscriptOf: aWorkSession.
	GtLWorkbenchExamples new
		writeHookRecord: 'sessionstart'
		of: aWorkSession
		data: (Dictionary new
				at: 'session_id' put: aWorkSession agent currentConversation conversationId;
				at: 'transcript_path' put: aTranscript fullName;
				yourself).
	aWorkSession workbench monitor tick.
	theCalls := aWorkSession toolCalls.
	self assert: theCalls size equals: 2.
	self assert: (aWorkSession isServedByTheAgentImage: theCalls first).
	self assert: (aWorkSession isServedByTheAgentImage: theCalls second) not.
	self assert: theCalls first imageToolCall notNil.
	self assert: theCalls second imageToolCall isNil.
	^ aWorkSession
]
