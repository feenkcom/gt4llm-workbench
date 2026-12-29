"
I test the agent colour of a Claude Code work session: how the colour the agent takes is read back, and when the workbench sends /color.

They cover:
- the colour the agent takes (/color writes an agent-color record into the transcript) is read back into the work session's appearance and persisted; /color default gives back the work session's own colour
- with {{gtMethod:GtLClaudeCodeAgentKind>>#setsAgentColor}} a Terminal run without a prompt, new or continued, opens with /color as its prompt file ({{gtMethod:GtLClaudeCodeAgentKind>>#terminalPromptOf:in:}}), while a run with a prompt types its prompt
- through ACP /color is not sent, and the request's notes say so ({{gtMethod:GtLClaudeCodeAgentKind>>#notesThroughAcp}})

They run on the memory workbench of {{gtClass:GtLWorkbenchExamples}} with its fake processes: no Claude Code runs. The example below shows the prompt file of a run without a prompt: the /color command with the work session's colour.

{{gtExample:GtLWorkSessionAgentColorExamples>>#terminalRunWithoutAPromptOpensWithTheColorCommand|codeExpanded=false|previewExpanded=true|previewShow=#gtContentsFor:|previewHeight=250}}
"
Class {
	#name : 'GtLWorkSessionAgentColorExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-Agent',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Agent'
}

{ #category : 'examples' }
GtLWorkSessionAgentColorExamples >> acpRequestSaysTheColorIsNotSet [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-6.4 agent-workbench/client-8.3 through ACP /color is not sent: the New session form''s notes say so when the agent kind sets the agent colour'>
	| aRequest |
	aRequest := GtLWorkbenchAcpExamples new
			acpRequestIn: GtLWorkbenchExamples new memoryWorkbench.
	self
		assert: (aRequest notes
				includes: 'the agent colour is not set through ACP: /color is a command of Claude in Terminal')
				not.
	aRequest claudeAgentKind setsAgentColor: true.
	self
		assert: (aRequest notes
				includes: 'the agent colour is not set through ACP: /color is a command of Claude in Terminal').
	^ aRequest
]

{ #category : 'examples' }
GtLWorkSessionAgentColorExamples >> agentColorFromTheTranscriptReachesTheAppearance [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-6.4 agent-workbench/client-8.3 the colour the agent takes (/color writes an agent-color record) is read back from the transcript into the work session''s appearance as the agent''s colour and persisted in session.json; /color default gives the work session''s own colour back'>
	| aWorkSession aTranscript anId |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	self assert: aWorkSession appearance agentColorName isNil.
	anId := aWorkSession agent currentConversation conversationId.
	aTranscript := self
			transcriptOf: aWorkSession
			lines: {'{"type":"agent-color","agentColor":"red","sessionId":"' , anId , '"}'}.
	self
		assert: aWorkSession agent currentConversation activity agentColor
		equals: 'red'.
	self assert: aWorkSession appearance agentColorName equals: 'red'.
	self assert: aWorkSession appearance effectiveColorName equals: 'red'.
	self
		assert: (GtLWorkSessionDescriptor readFromDirectory: aWorkSession directory) appearance
				agentColorName
		equals: 'red'.
	aTranscript
		writeStreamDo: [ :aStream | 
			aStream
				setToEnd;
				nextPutAll: '{"type":"agent-color","agentColor":"default","sessionId":"' , anId , '"}';
				lf ].
	aWorkSession workbench monitor tick.
	self assert: aWorkSession appearance agentColorName isNil.
	self
		assert: aWorkSession appearance effectiveColorName
		equals: aWorkSession appearance colorName.
	^ aWorkSession
]

{ #category : 'fixtures' }
GtLWorkSessionAgentColorExamples >> colorSessionIn: aWorkbench [
	"A Terminal work session created without a prompt, whose agent kind sets the agent colour."

	| aRequest |
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	aRequest prompt: ''.
	aRequest claudeAgentKind setsAgentColor: true.
	^ GtLWorkbenchClaudeSettingsExamples new create: aRequest
]

{ #category : 'examples' }
GtLWorkSessionAgentColorExamples >> continuedRunWithoutAPromptSetsTheColorAgain [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-6.4 agent-workbench/client-8.3 a continued Terminal run without a prompt opens with /color too, in the colour the agent last took (claude --resume <id> "/color <colour>" adds an agent-color record, checked live)'>
	| aWorkSession anOperation aRun aLine anAgentColor |
	aWorkSession := self colorSessionIn: GtLWorkbenchExamples new memoryWorkbench.
	anAgentColor := aWorkSession appearance colorName = 'red'
			ifTrue: [ 'blue' ]
			ifFalse: [ 'red' ].
	self
		transcriptOf: aWorkSession
		lines: {'{"type":"agent-color","agentColor":"' , anAgentColor , '","sessionId":"'
					, aWorkSession agent currentConversation conversationId , '"}'}.
	self assert: aWorkSession stopAgent isDone.
	anOperation := aWorkSession
			launch: (GtLAgentLaunch continueConversationWith: '').
	self assert: anOperation isDone description: [ anOperation summary ].
	aRun := aWorkSession agent currentRun.
	self
		assert: (aWorkSession fileNamed: 'prompt-' , aRun launchId , '.md') contents
		equals: '/color ' , anAgentColor.
	aLine := GtLWorkbenchExamples new commandLineOf: aWorkSession.
	self assert: (aLine includesSubstring: ' --resume ').
	self assert: (aLine includesSubstring: '"$(cat ').
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkSessionAgentColorExamples >> promptedRunTypesItsPromptAndAKindWithoutTheOptionTypesNothing [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-6.4 agent-workbench/client-8.3 a Terminal run with a prompt types its prompt, not /color, and a Claude kind without setsAgentColor starts without a prompt file to type'>
	| aWorkbench aRequest aWorkSession |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	aRequest claudeAgentKind setsAgentColor: true.
	aWorkSession := GtLWorkbenchClaudeSettingsExamples new create: aRequest.
	self
		assert: (aWorkSession
				fileNamed: 'prompt-' , aWorkSession agent currentRun launchId , '.md')
				contents
		equals: 'Reply with the word READY and nothing else.'.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	aRequest prompt: ''.
	aWorkSession := GtLWorkbenchClaudeSettingsExamples new create: aRequest.
	self
		assert: ((GtLWorkbenchExamples new commandLineOf: aWorkSession)
				includesSubstring: '$(cat') not.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkSessionAgentColorExamples >> terminalRunWithoutAPromptOpensWithTheColorCommand [
	<gtExample>
	<return: #FileReference>
	<gtLRequirement: 'agent-workbench/client-6.4 agent-workbench/client-8.3 with setsAgentColor (persisted) a Terminal run without a prompt opens with /color <the work session''s colour> (a local command of Claude Code, no turn, checked live), written as its prompt file, while the run records no prompt and the hand resume line types nothing'>
	| aWorkSession aRun |
	aWorkSession := self colorSessionIn: GtLWorkbenchExamples new memoryWorkbench.
	self
		assert: (GtLAgentKind fromSpecDictionary: aWorkSession spec agentKind asSpecDictionary)
				setsAgentColor.
	aRun := aWorkSession agent currentRun.
	self assert: aRun prompt isEmpty.
	self
		assert: (aWorkSession fileNamed: 'prompt-' , aRun launchId , '.md') contents
		equals: '/color ' , aWorkSession appearance colorName.
	self
		assert: ((GtLWorkbenchExamples new commandLineOf: aWorkSession)
				includesSubstring: '"$(cat ').
	self
		assert: ((aWorkSession spec agentKind
				resumeLineFor: aWorkSession agent currentConversation
				in: aWorkSession) includesSubstring: '$(cat') not.
	^ aWorkSession fileNamed: 'prompt-' , aRun launchId , '.md'
]

{ #category : 'fixtures' }
GtLWorkSessionAgentColorExamples >> transcriptOf: aWorkSession lines: theLines [
	"A transcript the current conversation's agent writes, announced by its SessionStart hook, then read by a tick of the monitor."

	| anExamples aTranscript |
	anExamples := GtLWorkbenchExamples new.
	aTranscript := aWorkSession agentHome / 'transcript.jsonl'.
	aTranscript
		writeStreamDo: [ :aStream | 
			theLines
				do: [ :each | 
					aStream
						nextPutAll: each;
						lf ] ].
	anExamples
		writeHookRecord: 'sessionstart'
		of: aWorkSession
		data: (Dictionary new
				at: 'session_id' put: aWorkSession agent currentConversation conversationId;
				at: 'transcript_path' put: aTranscript fullName;
				yourself).
	aWorkSession workbench monitor tick.
	^ aTranscript
]
