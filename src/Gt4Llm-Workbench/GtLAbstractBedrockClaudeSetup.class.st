"
I am a Claude setup that runs Claude Code through Amazon Bedrock with an AWS profile and region.

I hold the profile and the region, persist them and sum them up; my subclass decides how they reach Claude Code. The workbench's own is {{gtClass:GtLBedrockClaudeSetup}}, which writes them into the agent folder; a client may add another subclass that hands them over its own way.
"
Class {
	#name : 'GtLAbstractBedrockClaudeSetup',
	#superclass : 'GtLClaudeSetup',
	#instVars : [
		'awsProfile',
		'awsRegion'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'testing' }
GtLAbstractBedrockClaudeSetup class >> isAbstract [
	^ self == GtLAbstractBedrockClaudeSetup
]

{ #category : 'accessing' }
GtLAbstractBedrockClaudeSetup >> awsProfile [
	^ awsProfile
]

{ #category : 'accessing' }
GtLAbstractBedrockClaudeSetup >> awsProfile: aStringOrNil [
	awsProfile := (aStringOrNil isNil or: [ aStringOrNil trimBoth isEmpty ])
			ifFalse: [ aStringOrNil trimBoth ]
]

{ #category : 'accessing' }
GtLAbstractBedrockClaudeSetup >> awsRegion [
	^ awsRegion
]

{ #category : 'accessing' }
GtLAbstractBedrockClaudeSetup >> awsRegion: aStringOrNil [
	awsRegion := (aStringOrNil isNil or: [ aStringOrNil trimBoth isEmpty ])
			ifFalse: [ aStringOrNil trimBoth ]
]

{ #category : 'editing' }
GtLAbstractBedrockClaudeSetup >> changeAwsProfileTo: aStringOrNil in: aWorkbench [
	self awsProfile: aStringOrNil
]

{ #category : 'editing' }
GtLAbstractBedrockClaudeSetup >> changeAwsRegionTo: aStringOrNil in: aWorkbench [
	self awsRegion: aStringOrNil
]

{ #category : 'printing' }
GtLAbstractBedrockClaudeSetup >> missingAwsValueText [
	^ self subclassResponsibility
]

{ #category : 'form' }
GtLAbstractBedrockClaudeSetup >> newFormElementOn: aForm [
	^ GtLBedrockSettingsElement on: aForm
]

{ #category : 'converting' }
GtLAbstractBedrockClaudeSetup >> readSpecParameters: aDictionary [
	super readSpecParameters: aDictionary.
	awsProfile := aDictionary at: 'awsProfile' ifAbsent: [ nil ].
	awsRegion := aDictionary at: 'awsRegion' ifAbsent: [ nil ]
]

{ #category : 'printing' }
GtLAbstractBedrockClaudeSetup >> summaryText [
	^ super summaryText , ', AWS profile '
		, (awsProfile ifNil: [ self missingAwsValueText ]) , ', region '
		, (awsRegion ifNil: [ self missingAwsValueText ])
]

{ #category : 'testing' }
GtLAbstractBedrockClaudeSetup >> usesAws [
	^ true
]

{ #category : 'converting' }
GtLAbstractBedrockClaudeSetup >> writeSpecParametersTo: aDictionary [
	super writeSpecParametersTo: aDictionary.
	aDictionary
		at: 'awsProfile' put: awsProfile;
		at: 'awsRegion' put: awsRegion
]
