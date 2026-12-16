"
I am the setup type of a coding agent: how it signs in and where its own folder is (Claude Code's Claude folder, Codex's home), the part of the agent kind the form chooses as one type (GtLClaudeSetup, GtLCodexSetup). I give the protocol both share: my agent kind class and the name the setting of offered types gives me (offerSettingName, setupTypeAliases), labels and summaries, my agent's login, which the caller opens (loginFor:in:), what runs the agent outside a wrapper (shellPrefixWith:), and the rule that my folder is an absolute path. My subclasses give the folder (folderPath, folderNoun) and what differs.
"
Class {
	#name : 'GtLAgentSetup',
	#superclass : 'GtLWorkbenchStrategy',
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'accessing' }
GtLAgentSetup class >> agentKindClass [
	^ self subclassResponsibility
]

{ #category : 'testing' }
GtLAgentSetup class >> isAbstract [
	^ self == GtLAgentSetup
]

{ #category : 'setup types' }
GtLAgentSetup class >> offerSettingName [
	"How settings.json names me in the setting of the setup types my agent kind offers (GtLAgentKind class>>#setupTypesSettingKey)."

	^ self new formChoice asString
]

{ #category : 'setup types' }
GtLAgentSetup class >> otherSetupTypeNames [
	^ #()
]

{ #category : 'setup types' }
GtLAgentSetup class >> setupTypeAliases [
	"The other names that still mean me in that setting and in the choice edits: otherSetupTypeNames and my older JSON types."

	^ self otherSetupTypeNames , self jsonTypeAliases
		collect: [ :each | each asSymbol ]
]

{ #category : 'initialization' }
GtLAgentSetup >> completeIn: aWorkbench [
	"A setup takes what it needs from the workbench that creates the work session unless it has it, such as Bedrock's values or the Codex home. What a kind gives only a request's first setup, such as the workbench's claudeFolder, is the kind's (GtLClaudeCodeAgentKind>>#newSetupIn:environment:)."

	
]

{ #category : 'accessing' }
GtLAgentSetup >> folderNoun [
	^ self subclassResponsibility
]

{ #category : 'accessing' }
GtLAgentSetup >> folderPath [
	"The path of my agent's own folder as stored, nil for its default."

	^ self subclassResponsibility
]

{ #category : 'printing' }
GtLAgentSetup >> folderSummaryText [
	^ self subclassResponsibility
]

{ #category : 'accessing' }
GtLAgentSetup >> formChoice [
	^ self subclassResponsibility
]

{ #category : 'printing' }
GtLAgentSetup >> formSummary [
	"How the agent's section of the form sums me up."

	^ self shortLabel
]

{ #category : 'testing' }
GtLAgentSetup >> hasRelativeFolder [
	"A typed folder the rules keep as typed: not absolute, so refused."

	^ self folderPath notNil and: [ (self folderPath beginsWith: '/') not ]
]

{ #category : 'accessing' }
GtLAgentSetup >> label [
	^ self class formLabel
]

{ #category : 'login' }
GtLAgentSetup >> loginFor: aSpec in: aWorkbench [
	"The login of my agent with what I set (open opens its terminal), for the agent of aSpec; offersLogin says whether the form offers it."

	^ self subclassResponsibility
]

{ #category : 'validating' }
GtLAgentSetup >> notesIn: aWorkbench folder: anAgentFolderOrNil [
	^ #()
]

{ #category : 'testing' }
GtLAgentSetup >> offersLogin [
	^ false
]

{ #category : 'accessing' }
GtLAgentSetup >> originLabel [
	^ self originNoun , ' (' , self shortLabel , ')'
]

{ #category : 'accessing' }
GtLAgentSetup >> originNoun [
	^ self subclassResponsibility
]

{ #category : 'validating' }
GtLAgentSetup >> problemsFor: aContext [
	self hasRelativeFolder
		ifTrue: [ ^ {self folderNoun , ' must be an absolute path: ' , self folderPath} ].
	^ #()
]

{ #category : 'environment' }
GtLAgentSetup >> shellPrefixWith: theEntries [
	"What runs the agent outside a wrapper (a resume line, a login): env with what I set and theEntries (name -> value). Empty when there is nothing to change."

	^ self subclassResponsibility
]

{ #category : 'accessing' }
GtLAgentSetup >> shortLabel [
	^ self subclassResponsibility
]

{ #category : 'printing' }
GtLAgentSetup >> summaryText [
	^ self label , ', ' , self folderSummaryText
]

{ #category : 'private' }
GtLAgentSetup >> trimmedPathOf: aPathOrNil [
	^ (aPathOrNil isNil or: [ aPathOrNil trimBoth isEmpty ])
		ifFalse: [ aPathOrNil trimBoth ]
]
