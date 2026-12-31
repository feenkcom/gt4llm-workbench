"
I am the setup type of a coding agent: one way the workbench offers to run it, with the agent's own folder (Claude Code's Claude folder, Codex's home).

The agent kind of a request holds one of me, chosen in the New session form or by a script, and the spec ({{gtClass:GtLWorkSessionSpec}}) persists me as a typed record ({{gtClass:GtLTypedRecord}}). My subclasses per agent are {{gtClass:GtLClaudeSetup}} and {{gtClass:GtLCodexSetup}}; a concrete subclass becomes a form choice through a class-side formLabel marked `<gtLWorkbenchFormChoice: n>`, and the workbench offers those its setting names ({{gtClass:GtLSetupTypesSetting}}).

What every setup type answers:
- {{gtMethod:GtLAgentSetup>>#completeIn:}}: take from the workbench the values I lack, such as Bedrock's or the Codex home, when a request takes me
- {{gtMethod:GtLAgentSetup>>#loginFor:in:}}: the login into my folder, which the caller opens; {{gtMethod:GtLAgentSetup>>#offersLoginIn:}} says whether the form and the workbench agent offer it, which None does not while the workbench image's login token logs Claude Code in
- {{gtMethod:GtLAgentSetup>>#shellPrefixWith:in:}}: what runs the agent outside a wrapper, such as a resume line or a login, with my variables set
- the labels and summaries of the form, the Overview and the profiles

My folder must be an absolute path: a relative one is a problem of the request ({{gtMethod:GtLAgentSetup>>#problemsFor:}}).
"
Class {
	#name : 'GtLAgentSetup',
	#superclass : 'GtLTypedRecord',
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

{ #category : 'views' }
GtLAgentSetup >> gtSetupFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Setup';
		priority: 5;
		question: 'Which setup type is this, which agent folder does the agent read its login and settings from, and does the workbench offer a login for it?';
		items: [ {'Type' -> self label.
				'Folder' -> self folderSummaryText.
				'Origin' -> self originLabel.
				'Offers a login' -> self loginOfferText.
				'Summary' -> self summaryText} ];
		column: 'Fact'
			text: [ :each | each key ]
			width: 120;
		column: 'Value'
			text: [ :each | each value ifNil: [ '' ] ifNotNil: [ :aValue | aValue asString ] ]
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

{ #category : 'accessing' }
GtLAgentSetup >> loginOfferText [
	"Whether I offer the login into my folder, for the setup view; offersLoginIn: decides it for a workbench."

	^ self offersLogin ifTrue: [ 'yes' ] ifFalse: [ 'no' ]
]

{ #category : 'validating' }
GtLAgentSetup >> notesIn: aWorkbench folder: anAgentFolderOrNil [
	^ #()
]

{ #category : 'testing' }
GtLAgentSetup >> offersLogin [
	^ false
]

{ #category : 'testing' }
GtLAgentSetup >> offersLoginIn: aWorkbench [
	"Whether the form and the workbench agent offer the login into my folder (loginFor:in:): where I offer one and it is needed."

	^ self offersLogin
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
GtLAgentSetup >> shellPrefixWith: theEntries in: aShell [
	"What runs the agent outside a wrapper (a resume line, a login), in the host's shell aShell: what I set and theEntries (name -> value), and what I remove. Empty when there is nothing to change."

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
