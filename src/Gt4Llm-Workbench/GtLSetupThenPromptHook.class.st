"
I am the lifecycle hook that runs a setup in the agent image once it is ready and builds the first prompt from its answer.

My setup source is Smalltalk code. At #afterImageReady my action, {{gtClass:GtLRunSetupAction}}, evaluates it in the image and persists its string answer as the work session's setup result. My prompt template holds {setup}, replaced by that answer, and {prompt}, replaced by the prompt of the request ({{gtMethod:GtLSetupThenPromptHook>>#promptFor:given:}}). Only the first prompt of the work session is built so; later prompts go as they are.

A request gets me with {{gtMethod:GtLWorkSessionRequest>>#runSetupSource:thenPrompt:}}, as in `aRequest runSetupSource: 'GtLMcpServer current objectStorage addNewObject: #ticket' thenPrompt: 'Fix the ticket stored as {setup}. {prompt}'` ({{gtMethod:GtLObjectStorage>>#addNewObject:}} answers the id of the stored object); the spec ({{gtClass:GtLWorkSessionSpec}}) keeps the source under the key setup and the template under prompt. Within the Create that runs the setup, the launch refers to the setup step's output; a later plan reads the setup result as a fact and holds the prompt rendered from it ({{gtMethod:GtLAgentLaunchPlanner>>#plannedPromptOf:in:from:}}).
"
Class {
	#name : 'GtLSetupThenPromptHook',
	#superclass : 'GtLLifecycleHook',
	#instVars : [
		'setupSource',
		'promptTemplate'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'persistence' }
GtLSetupThenPromptHook class >> jsonType [
	^ 'setupThenPrompt'
]

{ #category : 'instance creation' }
GtLSetupThenPromptHook class >> setupSource: aSetupSource prompt: aTemplate [
	^ self new setSetupSource: aSetupSource prompt: aTemplate
]

{ #category : 'actions' }
GtLSetupThenPromptHook >> actionsAt: aPoint for: aWorkSession [
	aPoint = #afterImageReady ifFalse: [ ^ #() ].
	^ {GtLRunSetupAction setup: setupSource}
]

{ #category : 'prompting' }
GtLSetupThenPromptHook >> promptFor: aPrompt given: aWorkSession [
	"Only the first prompt of the work session is built from the template: {setup}, the string the setup answered, and {prompt}, the prompt of the request. Later prompts (sendPrompt, continue) go as they are."

	aWorkSession agent latestRun ifNotNil: [ ^ aPrompt ].
	^ (promptTemplate
		copyReplaceAll: '{setup}'
		with: (aWorkSession setupResult ifNil: [ '' ]))
		copyReplaceAll: '{prompt}'
		with: aPrompt
]

{ #category : 'converting' }
GtLSetupThenPromptHook >> readSpecParameters: aDictionary [
	setupSource := aDictionary at: 'setup' ifAbsent: [ '1' ].
	promptTemplate := aDictionary at: 'prompt' ifAbsent: [ '{setup}' ]
]

{ #category : 'initialization' }
GtLSetupThenPromptHook >> setSetupSource: aSetupSource prompt: aTemplate [
	setupSource := aSetupSource.
	promptTemplate := aTemplate
]

{ #category : 'converting' }
GtLSetupThenPromptHook >> writeSpecParametersTo: aDictionary [
	aDictionary
		at: 'setup' put: setupSource;
		at: 'prompt' put: promptTemplate
]
