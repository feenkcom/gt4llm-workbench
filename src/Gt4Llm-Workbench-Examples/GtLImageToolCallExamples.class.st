"
I test how a tool call in the agent's transcript links to the call that the agent image's MCP server ran ({{gtClass:GtLImageToolCall}}).

A work session of the example workbench gets a transcript with one call to the agent image's MCP server and one built-in Bash call ({{gtMethod:GtLImageToolCallExamples>>#workSessionWithAnImageToolCall}}). The fake host of the example workbench plays the agent image. It answers the look-up with a local stand-in for the remote object: the executed tool call of a real {{gtClass:GtLMcpServer}} ({{gtClass:GtLExecutedToolCalls}}). So no image or process runs.

They cover:
- finding the call: by its tool use id, or else by its tool, arguments and time; its tool message opens, also for a failed call ({{gtMethod:GtLImageToolCallExamples>>#imageToolCallOpensTheRemoteObject}})
- why a call cannot be found: it is a built-in tool, the image is not running or does not respond, or it has an older agent-image package ({{gtMethod:GtLImageToolCallExamples>>#imageToolCallSaysWhyItCannotBeFound}}); or the call is of an earlier run of the image, or one the image did not keep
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
GtLImageToolCallExamples >> acpImageToolCallOpensTheAcpToolCall [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.14 a tool call of an ACP run also opens the ACP tool call of the agent image''s driver; an agent image whose driver cannot look it up says so'>
	| theAcpExamples aWorkSession aTranscript aToolCall anImageToolCall anAcpToolCall aScripter |
	theAcpExamples := GtLWorkbenchAcpExamples new.
	aWorkSession := theAcpExamples acpLaunchCapturesTheIdentity.
	aTranscript := aWorkSession currentConversation transcriptFile.
	aTranscript parent ensureCreateDirectory.
	aTranscript
		writeStreamDo: [ :aStream | 
			(self transcriptLinesFrom: aWorkSession currentRun startedAt + 2 seconds)
				do: [ :each | 
					aStream
						nextPutAll: each;
						lf ] ].
	aWorkSession workbench monitor tick.
	aToolCall := aWorkSession activity allToolCalls first.
	anImageToolCall := aToolCall imageToolCall.
	self assert: anImageToolCall hasAcpToolCall.
	self
		assert: anImageToolCall acpToolCallSource
		equals: 'GtLAcpSessionDriver current toolCallWithId: ''' , self toolUseId , ''' of: '''
				, aWorkSession currentRun launchId , ''''.
	aScripter := self scripterOn: anImageToolCall.
	GtLWorkbenchScripterExamples new click: #'image-tool-call-acp' in: aScripter.
	self assert: aScripter element pages size equals: 2.
	anAcpToolCall := self objectOfTheLastPageIn: aScripter.
	self assert: anAcpToolCall class equals: GtLACPToolCall.
	self assert: anAcpToolCall id equals: self toolUseId.
	self assert: anImageToolCall acpProblem isNil.
	(theAcpExamples acpImageOf: aWorkSession workbench) beOlderDriver.
	anImageToolCall
		acpToolCallThen: [ :anObject | self assert: anObject == anImageToolCall ].
	self
		assert: (anImageToolCall acpProblem
				beginsWith: 'this agent image cannot look up ACP tool calls').
	self
		assert: (GtLWorkbenchExamples new createdWorkSession spec launchMode
				acpToolCallSourceFor: self toolUseId
				in: nil) isNil.
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'fixtures' }
GtLImageToolCallExamples >> answerAsTheImageIn: aWorkSession with: anExecutedToolCall [
	"The fake image finds anExecutedToolCall, or nothing, and answers what the source then asks of it. A remote image answers a PharoLink proxy instead of an object."

	aWorkSession environment host processes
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

{ #category : 'examples' }
GtLImageToolCallExamples >> chatToolCallOffersTheImageToolCall [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.14 in the Chat, a tool call of the agent image''s MCP server has a small inspect button that opens its link to the image; a built-in tool has none, and a click on the row still opens the tool call'>
	| aWorkSession aScripter aTurn theRows anImageToolCall |
	aWorkSession := self workSessionWithAnImageToolCall.
	self answerAsTheImageIn: aWorkSession with: nil.
	aScripter := GtLWorkSessionViewsExamples new
			scripterOn: aWorkSession
			tab: 'Chat'.
	aTurn := (aScripter element query // GtLFullChatElement) anyOne turnElements
			first.
	theRows := aTurn toolCallElements.
	self assert: theRows size equals: 2.
	self assert: (theRows first childWithId: #'tool-call-in-image') notNil.
	self
		assert: (theRows second children
				noneSatisfy: [ :each | each id asSymbol = #'tool-call-in-image' ]).
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Expand the tool calls of the turn';
				onChildFromBlock: [ :anElement | (aTurn query // #work) anyOne ] ].
	aScripter pulseUntilReady.
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Inspect the gtoolkit call in the agent image';
				onChildFromBlock: [ :anElement | theRows first childWithId: #'tool-call-in-image' ] ].
	aScripter pulseUntilReady.
	self assert: aScripter element pages size equals: 2.
	anImageToolCall := self objectOfTheLastPageIn: aScripter.
	self assert: anImageToolCall class equals: GtLImageToolCall.
	self
		assert: anImageToolCall toolCall == aWorkSession activity allToolCalls first.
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
		equals: aWorkSession activity allToolCalls second.
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'fixtures' }
GtLImageToolCallExamples >> executedToolCallFor: anAgentToolCall [
	"A local stand-in for the remote object: the agent image's executed tool call of the agent's call."

	| aServer |
	aServer := GtLMcpServer new
			port: 8300;
			yourself.
	(aServer
		addToolMessageForCall: (GtLFunctionToolCall new
				id: anAgentToolCall id;
				name: anAgentToolCall toolName;
				rawArguments: anAgentToolCall input))
		createdAt: anAgentToolCall startedAt;
		output: (GtLWrappedObjectModel new model: 7).
	^ (GtLExecutedToolCalls servers: {8300 -> aServer}) withId: anAgentToolCall id
]

{ #category : 'examples' }
GtLImageToolCallExamples >> imageToolCallLookedUpWithoutItsIdSaysWhy [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.14 a tool call the agent image finds by its tool, arguments and time says why: the image has no call with its tool use id, or the transcript has none; one it does not find says what was looked for'>
	| aWorkSession aToolCall aServer anExecuted anImageToolCall aCallWithoutId |
	aWorkSession := self workSessionWithAnImageToolCall.
	aToolCall := aWorkSession activity allToolCalls first.
	aServer := GtLMcpServer new
			port: 8300;
			yourself.
	(aServer
		addToolMessageForCall: (GtLFunctionToolCall new
				name: aToolCall toolName;
				rawArguments: aToolCall input asDictionary))
		createdAt: aToolCall startedAt;
		output: (GtLWrappedObjectModel new model: 7).
	anExecuted := (GtLExecutedToolCalls servers: {8300 -> aServer})
			detectId: aToolCall id
			name: aToolCall toolName
			arguments: (STONJSON toString: aToolCall input)
			from: aToolCall startedAt
			to: aToolCall endedAt.
	self assert: anExecuted matchedBy equals: #nameArgumentsAndTime.
	self answerAsTheImageIn: aWorkSession with: anExecuted.
	anImageToolCall := aToolCall imageToolCall lookedUp.
	self assert: anImageToolCall state equals: #available.
	self
		assert: anImageToolCall reason
		equals: 'found by the tool name, the arguments and the time (no call in the agent image has its tool use id)'.
	aCallWithoutId := (GtLAgentToolCall
			fromDictionary: (Dictionary new
					at: 'name' put: 'mcp__gtoolkit__smalltalkCodeEvaluation';
					at: 'input' put: aToolCall input;
					yourself))
			startedAt: aToolCall startedAt;
			workSession: aWorkSession;
			yourself.
	self
		assert: aCallWithoutId imageToolCall lookedUp reason
		equals: 'found by the tool name, the arguments and the time (the transcript has no tool use id for it)'.
	self answerAsTheImageIn: aWorkSession with: nil.
	self
		assert: aCallWithoutId imageToolCall refresh reason
		equals: 'the transcript has no tool use id for the call, and the MCP servers of the agent image have no call of the same tool with the same arguments at that time (an older agent-image package cannot look it up)'.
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
	anImageToolCall := aWorkSession activity allToolCalls first imageToolCall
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
	aToolCall := aWorkSession activity allToolCalls first.
	anExecuted := self executedToolCallFor: aToolCall.
	self answerAsTheImageIn: aWorkSession with: anExecuted.
	anImageToolCall := aToolCall imageToolCall lookedUp.
	self assert: aToolCall imageToolCall == anImageToolCall.
	self assert: anImageToolCall state equals: #available.
	self assert: anImageToolCall reason equals: 'found by the tool use id'.
	self assert: (anImageToolCall facts at: 'port') equals: 8300.
	self
		assert: anImageToolCall vmSessionId
		equals: aWorkSession controlChannel remoteVmSessionId.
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
	<gtLRequirement: 'agent-workbench/request-6.14 a tool call that cannot be inspected in the agent image says why: a built-in tool, an image that is not running or does not respond, a call of an earlier run of the image, or a call the image has not kept; an image with an older agent-image package is searched with gt4llm alone'>
	| aWorkSession theCalls aBash anImageToolCall anEarlierCall theResilience |
	aWorkSession := self workSessionWithAnImageToolCall.
	theCalls := aWorkSession activity allToolCalls.
	aBash := theCalls second imageToolCall lookedUp.
	self assert: aBash state equals: #notServedByTheImage.
	self
		assert: aBash reason
		equals: 'Bash is a tool of the agent itself, not of an MCP server'.
	aBash remoteObjectThen: [ :anObject | self assert: anObject == aBash ].
	self assert: aBash evaluation isNil.
	self answerAsTheImageIn: aWorkSession with: nil.
	anImageToolCall := theCalls first imageToolCall lookedUp.
	self assert: anImageToolCall state equals: #notFound.
	self
		assert: anImageToolCall reason
		equals: 'the MCP servers of the agent image have no call with this tool use id, nor one of the same tool with the same arguments at that time (an older agent-image package looks only for the id, on its current MCP server)'.
	self
		assert: (anImageToolCall evaluation source
				includesSubstring: 'ifNil: [ (GtLMcpServer current ifNotNil: [ :aServer | aServer historySnapshot detect: [ :each | each toolCall id = '''
						, self toolUseId).
	self
		assert: (Smalltalk compiler evaluate: anImageToolCall evaluation source) isNil.
	self
		assert: (Smalltalk compiler evaluate: (anImageToolCall olderLookupSourceAnswering: true))
				isNil.
	anEarlierCall := (GtLAgentToolCall
			fromDictionary: (Dictionary new
					at: 'id' put: 'toolu_bdrk_00Earlier';
					at: 'name' put: 'mcp__gtoolkit__smalltalkCodeEvaluation';
					at: 'input' put: Dictionary new;
					yourself))
			startedAt: aWorkSession imageController imageProcess startedAt - 1 hour;
			workSession: aWorkSession;
			yourself.
	self
		assert: anEarlierCall imageToolCall lookedUp reason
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
	<gtLRequirement: 'agent-workbench/request-6.14 wherever a tool call of a work session opens (the Chat, the Timeline, the cards and the overview), it has the In the agent image view and the Inspect in the agent image action'>
	| aWorkSession aToolCall theBarObjects aScripter anImageToolCall |
	aWorkSession := self workSessionWithAnImageToolCall.
	self answerAsTheImageIn: aWorkSession with: nil.
	aToolCall := aWorkSession activity allToolCalls first.
	theBarObjects := (GtLWorkSessionTimeline of: aWorkSession) lanes
			flatCollect: [ :each | each bars collect: [ :aBar | aBar object ] ].
	self assert: (theBarObjects anySatisfy: [ :each | each == aToolCall ]).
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
	self assert: anImageToolCall == aToolCall imageToolCall.
	self assert: anImageToolCall state equals: #notFound.
	self
		assert: ((aWorkSession activity allToolCalls second gtViewsInContext: GtPhlowContext new)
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
	aWorkSession spec
		mcpServers: {GtLHttpMcpServer new
					name: 'docs.example';
					url: 'https://docs.example.com/mcp';
					yourself}.
	aDocsTool := (GtLAgentToolCall
			fromDictionary: (Dictionary new
					at: 'id' put: 'toolu_bdrk_05Docs';
					at: 'name' put: 'mcp__docs_example__search_pages';
					yourself))
			workSession: aWorkSession;
			yourself.
	self assert: aDocsTool serverName equals: 'docs_example'.
	self assert: aDocsTool toolName equals: 'search_pages'.
	self assert: aDocsTool shortName equals: 'docs_example: search_pages'.
	self assert: aDocsTool kindName equals: 'docs_example'.
	self assert: aDocsTool mcpServer name equals: 'docs.example'.
	self assert: aDocsTool isServedByTheAgentImage not.
	self
		assert: aDocsTool imageToolCall reason
		equals: 'mcp__docs_example__search_pages is a tool of docs.example (HTTP), which the agent image does not serve'.
	anImageTool := (GtLAgentToolCall
			fromDictionary: (Dictionary new
					at: 'name' put: 'mcp__gt_image__smalltalkCodeEvaluation';
					yourself))
			workSession: aWorkSession;
			yourself.
	self assert: anImageTool serverName equals: 'gt_image'.
	self assert: anImageTool shortName equals: 'gt_image: smalltalkCodeEvaluation'.
	self assert: anImageTool mcpServer isNil.
	self
		assert: anImageTool imageToolCall reason
		equals: 'no MCP server of this work session is named gt_image'.
	self
		assert: aWorkSession activity allToolCalls first mcpServer isServedByTheAgentImage.
	self
		assert: (GtLAgentToolCall
				fromDictionary: (Dictionary new
						at: 'name' put: 'mcp__solo';
						yourself)) shortName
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
	<gtLRequirement: 'agent-workbench/request-6.14 the tool calls the monitor reads from a work session''s transcript know their work session, so they can be looked up in its image'>
	| aWorkSession aTranscript theCalls |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aTranscript := GtLWorkSessionViewsExamples new
			write: (self transcriptLinesFrom: aWorkSession currentRun startedAt + 2 seconds)
			intoTranscriptOf: aWorkSession.
	GtLWorkbenchExamples new
		writeHookRecord: 'sessionstart'
		of: aWorkSession
		data: (Dictionary new
				at: 'session_id' put: aWorkSession currentConversation conversationId;
				at: 'transcript_path' put: aTranscript fullName;
				yourself).
	aWorkSession workbench monitor tick.
	theCalls := aWorkSession activity allToolCalls.
	self assert: theCalls size equals: 2.
	self
		assert: (theCalls allSatisfy: [ :each | each workSession == aWorkSession ]).
	self assert: theCalls first isServedByTheAgentImage.
	self assert: theCalls second isServedByTheAgentImage not.
	^ aWorkSession
]
