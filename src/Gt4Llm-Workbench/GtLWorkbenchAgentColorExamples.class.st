"
I am the examples of the agent's colour: read back from the transcript into the work session's appearance, and sent as /color to a Terminal run without a prompt.
"
Class {
	#name : 'GtLWorkbenchAgentColorExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Examples'
}

{ #category : 'examples' }
GtLWorkbenchAgentColorExamples >> acpRequestSaysTheColorIsNotSet [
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
GtLWorkbenchAgentColorExamples >> agentColorFromTheTranscriptReachesTheAppearance [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-6.4 agent-workbench/client-8.3 the colour the agent takes (/color writes an agent-color record) is read back from the transcript into the work session''s appearance as the agent''s colour and persisted in session.json; /color default gives the work session''s own colour back'>
	| aWorkSession aTranscript anId |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	self assert: aWorkSession appearance agentColorName isNil.
	anId := aWorkSession currentConversation conversationId.
	aTranscript := self
			transcriptOf: aWorkSession
			lines: {'{"type":"agent-color","agentColor":"red","sessionId":"' , anId , '"}'}.
	self assert: aWorkSession currentConversation activity agentColor equals: 'red'.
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
GtLWorkbenchAgentColorExamples >> colorSessionIn: aWorkbench [
	"A Terminal work session created without a prompt, whose agent kind sets the agent colour."

	| aRequest |
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	aRequest prompt: ''.
	aRequest claudeAgentKind setsAgentColor: true.
	^ GtLWorkbenchClaudeSettingsExamples new create: aRequest
]

{ #category : 'examples' }
GtLWorkbenchAgentColorExamples >> continuedRunWithoutAPromptSetsTheColorAgain [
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
					, aWorkSession currentConversation conversationId , '"}'}.
	self assert: aWorkSession stopAgent isDone.
	anOperation := aWorkSession continueConversationWith: ''.
	self assert: anOperation isDone description: [ anOperation summary ].
	aRun := aWorkSession currentRun.
	self
		assert: (aWorkSession fileNamed: 'prompt-' , aRun launchId , '.md') contents
		equals: '/color ' , anAgentColor.
	aLine := GtLWorkbenchExamples new commandLineOf: aWorkSession.
	self assert: (aLine includesSubstring: ' --resume ').
	self assert: (aLine includesSubstring: '"$(cat ').
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchAgentColorExamples >> promptedRunTypesItsPromptAndAKindWithoutTheOptionTypesNothing [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-6.4 agent-workbench/client-8.3 a Terminal run with a prompt types its prompt, not /color, and a Claude kind without setsAgentColor starts without a prompt file to type'>
	| aWorkbench aRequest aWorkSession |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	aRequest claudeAgentKind setsAgentColor: true.
	aWorkSession := GtLWorkbenchClaudeSettingsExamples new create: aRequest.
	self
		assert: (aWorkSession fileNamed: 'prompt-' , aWorkSession currentRun launchId , '.md')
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
GtLWorkbenchAgentColorExamples >> terminalRunWithoutAPromptOpensWithTheColorCommand [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-6.4 agent-workbench/client-8.3 with setsAgentColor (persisted) a Terminal run without a prompt opens with /color <the work session''s colour> (a local command of Claude Code, no turn, checked live), written as its prompt file, while the run records no prompt and the hand resume line types nothing'>
	| aWorkSession aRun |
	aWorkSession := self colorSessionIn: GtLWorkbenchExamples new memoryWorkbench.
	self
		assert: (GtLAgentKind fromSpecDictionary: aWorkSession spec agentKind asSpecDictionary)
				setsAgentColor.
	aRun := aWorkSession currentRun.
	self assert: aRun prompt isEmpty.
	self
		assert: (aWorkSession fileNamed: 'prompt-' , aRun launchId , '.md') contents
		equals: '/color ' , aWorkSession appearance colorName.
	self
		assert: ((GtLWorkbenchExamples new commandLineOf: aWorkSession)
				includesSubstring: '"$(cat ').
	self
		assert: ((aWorkSession spec agentKind
				resumeLineFor: aWorkSession currentConversation
				in: aWorkSession) includesSubstring: '$(cat') not.
	^ aWorkSession
]

{ #category : 'fixtures' }
GtLWorkbenchAgentColorExamples >> transcriptOf: aWorkSession lines: theLines [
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
				at: 'session_id' put: aWorkSession currentConversation conversationId;
				at: 'transcript_path' put: aTranscript fullName;
				yourself).
	aWorkSession workbench monitor tick.
	^ aTranscript
]
