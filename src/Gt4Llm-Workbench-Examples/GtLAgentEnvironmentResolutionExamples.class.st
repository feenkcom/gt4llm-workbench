"
I am the examples of the rules by which the environment of an agent is resolved ({{gtClass:GtLAgentEnvironmentResolution}}): the work session's names first, the workbench image's values only for the names inherited, the names a setup removes dropped last, HOME the agent home unless the work session sets it.
"
Class {
	#name : 'GtLAgentEnvironmentResolutionExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-Agent',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Agent'
}

{ #category : 'examples' }
GtLAgentEnvironmentResolutionExamples >> aNameTheSetupRemovesIsDroppedAlsoWhenTheWorkSessionInheritsIt [
	<gtExample>
	| aRequest aResolution anEntry |
	aRequest := GtLWorkbenchExamples new request.
	aRequest draftSpec agent
		environment: (GtLAgentEnvironmentVariables new
				inherit: 'HOME';
				inherit: 'CLAUDE_CODE_USE_BEDROCK';
				yourself).
	aRequest
		useClaudeSetup: (GtLExampleGatewayClaudeSetup new
				claudeFolder: (self agentHome / '.claude-gateway') fullName;
				yourself).
	aResolution := GtLAgentEnvironmentResolution
			spec: aRequest spec
			inherited: (Dictionary new
					at: 'CLAUDE_CODE_USE_BEDROCK' put: '1';
					yourself)
			agentHome: self agentHome.
	anEntry := aResolution entries
			detect: [ :each | each name = 'CLAUDE_CODE_USE_BEDROCK' ].
	self assert: anEntry isPassed not.
	self
		assert: anEntry origin
		equals: aRequest spec agentKind variablesOriginLabel.
	self
		assert: (aResolution passedVariables includesKey: 'CLAUDE_CODE_USE_BEDROCK') not.
	self assert: (aResolution passedVariables includesKey: 'CLAUDE_CONFIG_DIR').
	^ aResolution
]

{ #category : 'examples' }
GtLAgentEnvironmentResolutionExamples >> aSpecWithoutAnAgentEnvironmentGivesNoEntries [
	<gtExample>
	| aSpec aResolution |
	aSpec := GtLWorkSessionSpec new.
	aResolution := GtLAgentEnvironmentResolution
			spec: aSpec
			inherited: Dictionary new
			agentHome: self agentHome.
	self assert: aResolution entries isEmpty.
	self assert: aResolution passedVariables isEmpty.
	^ aResolution
]

{ #category : 'support' }
GtLAgentEnvironmentResolutionExamples >> agentHome [
	^ FileSystem memory root / 'home' / 'agent'
]

{ #category : 'examples' }
GtLAgentEnvironmentResolutionExamples >> homeIsTheAgentHomeUnlessTheWorkSessionSetsItLiterally [
	<gtExample>
	| anInheriting aLiteral |
	anInheriting := GtLAgentEnvironmentResolution
			spec: (self
					specWithNoneSetupAnd: (GtLAgentEnvironmentVariables new
							inherit: 'HOME';
							yourself))
			inherited: (Dictionary new
					at: 'HOME' put: '/home/workbench-image';
					yourself)
			agentHome: self agentHome.
	self
		assert: (anInheriting passedVariables at: 'HOME')
		equals: self agentHome fullName.
	self
		assert: (anInheriting entries detect: [ :each | each name = 'HOME' ]) origin
		equals: 'agent home'.
	aLiteral := GtLAgentEnvironmentResolution
			spec: (self
					specWithNoneSetupAnd: (GtLAgentEnvironmentVariables new
							at: 'HOME' literal: '/home/mine';
							yourself))
			inherited: (Dictionary new
					at: 'HOME' put: '/home/workbench-image';
					yourself)
			agentHome: self agentHome.
	self assert: (aLiteral passedVariables at: 'HOME') equals: '/home/mine'.
	^ aLiteral
]

{ #category : 'examples' }
GtLAgentEnvironmentResolutionExamples >> onlyTheNoneSetupInheritsTheClaudeLoginToken [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.8 only None passes the workbench image''s Claude login token CLAUDE_CODE_OAUTH_TOKEN: Bedrock does not use it and a gateway never gets it'>
	<return: #GtLAgentEnvironmentResolution>
	| aName anInherited aNone |
	aName := GtLNoSettingsClaudeSetup loginTokenVariableName.
	anInherited := Dictionary new
			at: aName put: 'example-login';
			yourself.
	aNone := GtLAgentEnvironmentResolution
			spec: (self specWithNoneSetupAnd: GtLAgentEnvironmentVariables new)
			inherited: anInherited
			agentHome: self agentHome.
	self assert: (aNone passedVariables at: aName) equals: 'example-login'.
	{GtLBedrockClaudeSetup new.
		GtLExampleGatewayClaudeSetup new}
		do: [ :each | 
			| aVariables |
			aVariables := GtLAgentEnvironmentVariables new.
			each addVariablesTo: aVariables.
			self assert: (aVariables variables includesKey: aName) not ].
	^ aNone
]

{ #category : 'support' }
GtLAgentEnvironmentResolutionExamples >> specWithNoneSetupAnd: anAgentEnvironment [
	| aRequest |
	aRequest := GtLWorkbenchExamples new request.
	self assert: (aRequest useClaudeSetupChoice: #none) lastRefusal isNil.
	aRequest draftSpec agent environment: anAgentEnvironment.
	^ aRequest spec
]

{ #category : 'examples' }
GtLAgentEnvironmentResolutionExamples >> theRulesViewListsTheEightRulesInTheirOrder [
	<gtExample>
	| aResolution theTexts |
	aResolution := self
			theWorkSessionsNamesComeFirstAndInheritOnlyTheWorkbenchImagesValuesTheyName.
	theTexts := aResolution ruleTexts asArray.
	self assert: theTexts size equals: 8.
	self
		assert: (theTexts collect: [ :each | each copyFrom: 1 to: 6 ])
		equals: #('Rule 1' 'Rule 2' 'Rule 3' 'Rule 4' 'Rule 5' 'Rule 6' 'Rule 7' 'Rule 8').
	self
		assert: (aResolution gtRulesFor: GtPhlowEmptyView new) title asString
		equals: 'Rules'.
	^ aResolution
]

{ #category : 'examples' }
GtLAgentEnvironmentResolutionExamples >> theWorkSessionsNamesComeFirstAndInheritOnlyTheWorkbenchImagesValuesTheyName [
	<gtExample>
	| aResolution theEntries thePassed |
	aResolution := GtLAgentEnvironmentResolution
			spec: (self
					specWithNoneSetupAnd: (GtLAgentEnvironmentVariables new
							at: 'GREETING' literal: 'hello';
							inherit: 'TOKEN';
							inherit: 'UNSET';
							yourself))
			inherited: (Dictionary new
					at: 'TOKEN' put: 'secret';
					at: 'OTHER' put: 'not asked';
					yourself)
			agentHome: self agentHome.
	theEntries := aResolution entries.
	self
		assert: ((theEntries first: 3) collect: [ :each | each name ]) asArray
		equals: #('GREETING' 'TOKEN' 'UNSET').
	self assert: (theEntries first: 3) asSet size equals: 3.
	self
		assert: ((theEntries first: 3) collect: [ :each | each origin ]) asSet asArray
		equals: #('work session').
	thePassed := aResolution passedVariables.
	self assert: (thePassed at: 'GREETING') equals: 'hello'.
	self assert: (thePassed at: 'TOKEN') equals: 'secret'.
	self assert: (thePassed includesKey: 'UNSET') not.
	self assert: (thePassed includesKey: 'OTHER') not.
	self
		assert: ((theEntries detect: [ :each | each name = 'TOKEN' ]) valueText
				includesSubstring: 'secret') not.
	^ aResolution
]

{ #category : 'examples' }
GtLAgentEnvironmentResolutionExamples >> withoutAClaudeLoginTokenInTheWorkbenchImageNoneIsPassed [
	"Without the login token in the workbench image's environment, None asks for nothing: no entry says that it is not passed."

	<gtExample>
	<return: #GtLAgentEnvironmentResolution>
	<gtLRequirement: 'agent-workbench/request-6.8 None passes the workbench image''s Claude login token CLAUDE_CODE_OAUTH_TOKEN by name when the image has it, and lists nothing when it has not'>
	| aName aResolution |
	aName := GtLNoSettingsClaudeSetup loginTokenVariableName.
	aResolution := GtLAgentEnvironmentResolution
			spec: (self specWithNoneSetupAnd: GtLAgentEnvironmentVariables new)
			inherited: Dictionary new
			agentHome: self agentHome.
	self assert: (aResolution entries noneSatisfy: [ :each | each name = aName ]).
	self assert: (aResolution passedVariables includesKey: aName) not.
	^ aResolution
]
