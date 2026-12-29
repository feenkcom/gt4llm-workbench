"
I am a step of Refresh configuration that asks the running agent image to write its agent configuration again, from the file just rendered.

I evaluate {{gtMethod:GtLAgentImageStartup>>#rewriteAgentConfigurationDryRun:causedBy:}} in the agent image through the control channel. Refresh configuration has two of me ({{gtMethod:GtLRewriteAgentConfigurationAction class>>#dryRun:}}):
- the dry run only answers the rows the image would write, so the change shows when the operation runs;
- the run writes them, also the keys and list elements the user removed since the image wrote them, which a start leaves removed.

Both answer the rows as JSON text, my output value, and my message lists the rows that change the agent folder. The source names my step as its cause, so a retry of the writing step gets the image's earlier answer instead of writing again.
"
Class {
	#name : 'GtLRewriteAgentConfigurationAction',
	#superclass : 'GtLEvaluateInImageAction',
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'instance creation' }
GtLRewriteAgentConfigurationAction class >> dryRun: aBoolean [
	^ self
		with: (Dictionary new
				at: 'label'
					put: (aBoolean
							ifTrue: [ 'Ask the agent image what it would write' ]
							ifFalse: [ 'Rewrite in the agent image' ]);
				at: 'dryRun' put: aBoolean;
				yourself)
]

{ #category : 'declaring' }
GtLRewriteAgentConfigurationAction class >> jsonType [
	^ 'agent.rewriteConfiguration'
]

{ #category : 'declaring' }
GtLRewriteAgentConfigurationAction class >> parameters [
	^ super parameters
		, {(GtLActionParameter named: #dryRun kind: #boolean) default: false}
]

{ #category : 'accessing' }
GtLRewriteAgentConfigurationAction >> intent [
	^ self isDryRun
		ifTrue: [ 'the agent image plans its agent configuration again, from the file just rendered, and answers what it would write; nothing is written' ]
		ifFalse: [ 'the agent image writes its agent configuration again, also the keys and list elements the user removed since it wrote them' ]
]

{ #category : 'testing' }
GtLRewriteAgentConfigurationAction >> isDryRun [
	^ (self at: #dryRun) == true
]

{ #category : 'running' }
GtLRewriteAgentConfigurationAction >> performIn: aContext [
	| aValue theRows |
	aValue := (self controllerIn: aContext)
			evaluate: (self sourceIn: aContext)
			in: aContext.
	theRows := (GtLCanonicalJson read: aValue)
			collect: [ :each | GtLAgentConfigurationRow fromDictionary: each ].
	aContext output: 'value' put: aValue.
	aContext message: (self summaryOf: theRows)
]

{ #category : 'running' }
GtLRewriteAgentConfigurationAction >> sourceIn: aContext [
	"The agent image's Refresh configuration, caused by my step (GtLAgentImageStartup>>#rewriteAgentConfigurationDryRun:causedBy:)."

	^ GtLAgentImageStartup
		rewriteAgentConfigurationDryRunSource: self isDryRun
		causedBy: (self causeIn: aContext)
]

{ #category : 'private' }
GtLRewriteAgentConfigurationAction >> summaryOf: theRows [
	^ (theRows select: [ :each | each changesTheFolder ])
		ifEmpty: [ 'the agent image''s files and keys are as its writer wants them' ]
		ifNotEmpty: [ :theChanges | 
			(self isDryRun ifTrue: [ 'would write: ' ] ifFalse: [ '' ])
				, ('; ' join: (theChanges collect: [ :each | each text ])) ]
]
