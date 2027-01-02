"
I am the step that renders a work session's agent configuration into agent-configuration.json in its session folder; the agent image writes the agent folder from that file.

I render with {{gtClass:GtLAgentConfigurationRenderer}}, which reads the instructions and skill pages again, into a {{gtClass:GtLRenderedAgentConfiguration}}. My check renders in memory and compares digests: when the file holds what I would write, my step is skipped and the file is left as it is; otherwise the step writes that same render, so a start renders once. At a start ({{gtMethod:GtLRenderAgentConfigurationAction class>>#atStart}}), a work session whose agent folder is written once ({{gtMethod:GtLAgentFolderPolicy>>#writesConfigurationAtEveryStart}}) keeps the render it has, so the agent image writes nothing new. My output digest is the digest of the rendered records.

I am a step of every start of a work session with an agent ({{gtClass:GtLStartImagePlanner}}) and the first step of Refresh configuration ({{gtClass:GtLRefreshConfigurationPlanner}}), which gives me a note ({{gtMethod:GtLRenderAgentConfigurationAction class>>#note:}}) when the image is not running: it writes the configuration at its next start.
"
Class {
	#name : 'GtLRenderAgentConfigurationAction',
	#superclass : 'GtLWorkSessionAction',
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'instance creation' }
GtLRenderAgentConfigurationAction class >> atStart [
	"The render of a start: a work session whose agent folder is written on request (GtLAgentFolderPolicy>>#writesConfigurationAtEveryStart) keeps the render it has."

	^ self
		with: (Dictionary new
				at: 'atStart' put: true;
				yourself)
]

{ #category : 'declaring' }
GtLRenderAgentConfigurationAction class >> hostIntent [
	^ #replaceFile
]

{ #category : 'declaring' }
GtLRenderAgentConfigurationAction class >> jsonType [
	^ 'agent.renderConfiguration'
]

{ #category : 'instance creation' }
GtLRenderAgentConfigurationAction class >> note: aString [
	^ self
		with: (Dictionary new
				at: 'note' put: aString;
				yourself)
]

{ #category : 'declaring' }
GtLRenderAgentConfigurationAction class >> outputs [
	^ #('digest')
]

{ #category : 'declaring' }
GtLRenderAgentConfigurationAction class >> parameters [
	^ {(GtLActionParameter named: #note kind: #string) default: nil.
		(GtLActionParameter named: #atStart kind: #boolean) default: false}
]

{ #category : 'running' }
GtLRenderAgentConfigurationAction >> checkIn: aContext [
	"Done when agent-configuration.json holds what this render would write, the same digest: the step is skipped, with that digest as its output. At a start (atStart), a work session whose agent folder is shared or existing keeps the render it has, so the agent image writes nothing new (Refresh configuration renders again). The check renders as the step does, in memory (GtLAgentConfigurationRenderer>>#partContributionsIn:), so it reads the instructions and skill pages again and writes nothing. The render the check of a step run made is the one the perform of that step run writes (GtLStepContext>>#checkMemo), so a start renders once; a Check now, made on a step of its own, leaves it as it is."

	| aWorkSession aPrevious aRendered |
	aWorkSession := self workSessionIn: aContext.
	aWorkSession spec agentKind
		ifNil: [ ^ GtLCheckResult impossible: 'the work session has no agent' ].
	aPrevious := [ GtLRenderedAgentConfiguration
			readFromDirectory: aWorkSession directory ]
			on: Error
			do: [ :anError | anError return: nil ].
	aPrevious
		ifNil: [ ^ GtLCheckResult
				needed: 'nothing is rendered into agent-configuration.json yet' ].
	((self at: #atStart) = true
		and: [ aWorkSession agentFolderPolicy writesConfigurationAtEveryStart not ])
		ifTrue: [ ^ GtLCheckResult
				satisfied: 'kept the render of ' , aPrevious renderedAt printString
						, ': the agent folder''s configuration is '
						, aWorkSession agentFolderPolicy configurationUpdateText
				outputs: (Dictionary new
						at: 'digest' put: aPrevious digest;
						yourself) ].
	aRendered := [ (GtLAgentConfigurationRenderer workSession: aWorkSession) render ]
			on: Error
			do: [ :anError | anError return: nil ].
	aRendered
		ifNil: [ ^ GtLCheckResult
				needed: 'the agent configuration could not be rendered to compare it; the step renders it again' ].
	aPrevious digest = aRendered digest
		ifFalse: [ aContext checkMemo: aRendered.
			^ GtLCheckResult
				needed: 'agent-configuration.json was last rendered at '
						, aPrevious renderedAt printString , ', digest '
						, (aPrevious digest first: 12) , '; this render differs' ].
	^ GtLCheckResult
		satisfied: (aWorkSession
				renderMessage: 'unchanged: '
				of: aRendered
				note: (self at: #note))
		outputs: (Dictionary new
				at: 'digest' put: aRendered digest;
				yourself)
]

{ #category : 'accessing' }
GtLRenderAgentConfigurationAction >> intent [
	^ 'reads the instructions and skill pages again and renders the agent configuration into agent-configuration.json in the session folder; the agent image writes the agent folder from it'
]

{ #category : 'accessing' }
GtLRenderAgentConfigurationAction >> label [
	^ 'Render the agent configuration'
]

{ #category : 'running' }
GtLRenderAgentConfigurationAction >> performIn: aContext [
	^ (self workSessionIn: aContext)
		renderAgentConfiguration: aContext
		note: (self at: #note)
		rendered: aContext checkMemo
]
