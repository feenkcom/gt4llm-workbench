"
I run a setup source, Smalltalk code, in the session image after it is ready and feed its string answer into the prompt: the prompt template holds {setup}, the setup source's answer, and {prompt}, the prompt of the request. The spec keeps the source under its key setup.
"
Class {
	#name : 'GtLSetupThenPromptHook',
	#superclass : 'GtLManagerHook',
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

{ #category : 'steps' }
GtLSetupThenPromptHook >> addAfterImageReadyStepsTo: anOperation for: aWorkSession [
	anOperation
		addStep: 'Run setup in the image'
		do: [ :aStep | 
			| aResult |
			aResult := aWorkSession controlChannel evaluate: setupSource.
			aResult isSuccess
				ifFalse: [ self error: 'setup failed: ' , aResult errorText ].
			aWorkSession setupResult: aResult value asString.
			aStep message: aWorkSession setupResult ]
]

{ #category : 'prompting' }
GtLSetupThenPromptHook >> promptFor: aPrompt given: aWorkSession [
	"Only the first prompt of the work session is built from the template: {setup}, the string the setup answered, and {prompt}, the prompt of the request. Later prompts (sendPrompt, continue) go as they are."

	aWorkSession latestRun ifNotNil: [ ^ aPrompt ].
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
