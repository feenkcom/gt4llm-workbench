"
I am a client-shaped Claude setup for examples: Claude Code through an LLM gateway at a base URL (a literal), without the Bedrock variables. A client adds a setup the same way, as a subclass of GtLClaudeSetup with a class-side formLabel marked <gtLWorkbenchFormChoice: n>, which the New session form then offers. I exist for the examples (isOfferedOnlyInExamples), so only workbenches that name me in their exampleFormChoiceClasses offer me.
"
Class {
	#name : 'GtLExampleGatewayClaudeSetup',
	#superclass : 'GtLClaudeSetup',
	#instVars : [
		'baseUrl'
	],
	#category : 'Gt4Llm-Workbench-Examples',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Examples'
}

{ #category : 'form' }
GtLExampleGatewayClaudeSetup class >> formLabel [
	<gtLWorkbenchFormChoice: 90>
	^ 'Claude through a gateway (example)'
]

{ #category : 'testing' }
GtLExampleGatewayClaudeSetup class >> isOfferedOnlyInExamples [
	^ true
]

{ #category : 'persistence' }
GtLExampleGatewayClaudeSetup class >> jsonType [
	^ 'example.gateway'
]

{ #category : 'environment' }
GtLExampleGatewayClaudeSetup >> addVariablesTo: anAgentEnvironment [
	super addVariablesTo: anAgentEnvironment.
	anAgentEnvironment at: 'ANTHROPIC_BASE_URL' literal: self baseUrl
]

{ #category : 'accessing' }
GtLExampleGatewayClaudeSetup >> baseUrl [
	^ baseUrl ifNil: [ 'https://llm-gateway.example.com' ]
]

{ #category : 'accessing' }
GtLExampleGatewayClaudeSetup >> baseUrl: aString [
	baseUrl := aString
]

{ #category : 'accessing' }
GtLExampleGatewayClaudeSetup >> formChoice [
	^ #exampleGateway
]

{ #category : 'converting' }
GtLExampleGatewayClaudeSetup >> readSpecParameters: aDictionary [
	super readSpecParameters: aDictionary.
	baseUrl := aDictionary at: 'baseUrl' ifAbsent: [ nil ]
]

{ #category : 'environment' }
GtLExampleGatewayClaudeSetup >> removedVariableNames [
	^ self class bedrockVariableNames
]

{ #category : 'accessing' }
GtLExampleGatewayClaudeSetup >> shortLabel [
	^ 'Gateway'
]

{ #category : 'converting' }
GtLExampleGatewayClaudeSetup >> writeSpecParametersTo: aDictionary [
	super writeSpecParametersTo: aDictionary.
	aDictionary at: 'baseUrl' put: baseUrl
]
