"
I am a client-shaped Claude setup for examples: Claude Code through an LLM gateway at a base URL, without the Bedrock variables.

I add `ANTHROPIC_BASE_URL` as a literal to the agent's environment ({{gtMethod:GtLExampleGatewayClaudeSetup>>#addVariablesTo:}}) and remove the Bedrock variables a user's shell may bring ({{gtMethod:GtLExampleGatewayClaudeSetup>>#removedVariableNames}}). A client adds a setup the same way: a subclass of {{gtClass:GtLClaudeSetup}} whose class-side form label is marked `<gtLWorkbenchFormChoice: n>` ({{gtMethod:GtLExampleGatewayClaudeSetup class>>#formLabel}}), which the New session form then offers. I exist for the examples ({{gtMethod:GtLExampleGatewayClaudeSetup class>>#isOfferedOnlyInExamples}}), so only workbenches whose system names me ({{gtMethod:GtLWorkbenchSystem>>#exampleFormChoiceClasses}}) offer me. Used by {{gtClass:GtLWorkSessionAgentExamples}}, {{gtMethod:GtLWorkbenchRequestFormExamples>>#exampleExtensionsAreOfferedOnlyOnExampleWorkbenches}}, {{gtClass:GtLWorkbenchAcpExamples}} and {{gtClass:GtLWorkbenchClaudeFolderExamples}}.
"
Class {
	#name : 'GtLExampleGatewayClaudeSetup',
	#superclass : 'GtLClaudeSetup',
	#instVars : [
		'baseUrl'
	],
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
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
