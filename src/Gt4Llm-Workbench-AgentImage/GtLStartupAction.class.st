"
I am one startup step of a work session, run by the agent image at every start.

The spec of a work session lists its steps as records (the role startupStep of session.json); {{gtClass:GtLStartupPlanner}} makes each the action of its type, and the startup operation of {{gtClass:GtLAgentImageStartup}} runs them in order, once per VM session. A subclass says what it does in {{gtMethod:GtLStartupAction>>#runIn:}}, which gets the startup: it binds services, logs and keeps what it makes through the run. A step is fatal ({{gtMethod:GtLStartupAction>>#isFatal}}: its failure fails the startup) unless it says it is best effort.

The steps of the agent-image package: {{gtClass:GtLStopDuplicateServersAction}}, {{gtClass:GtLStartMcpServerAction}}, {{gtClass:GtLStartPharoLinkAction}}, {{gtClass:GtLMarkWorldsStartupAction}}, {{gtClass:GtLApplySentChangesAction}} and {{gtClass:GtLWriteAgentConfigurationAction}}. A client adds its own as a {{gtClass:GtLBlockStartupAction}} or as a subclass in its own package: a fresh agent image loads the package of every image-side step its spec names ({{gtMethod:GtLWorkSessionSpec>>#bootstrapPackages}}).
"
Class {
	#name : 'GtLStartupAction',
	#superclass : 'GtLAction',
	#category : 'Gt4Llm-Workbench-AgentImage-Image',
	#package : 'Gt4Llm-Workbench-AgentImage',
	#tag : 'Image'
}

{ #category : 'declaring' }
GtLStartupAction class >> isAbstract [
	^ self == GtLStartupAction
]

{ #category : 'persistence' }
GtLStartupAction class >> jsonRole [
	^ #startupStep
]

{ #category : 'testing' }
GtLStartupAction >> appliesSentChanges [
	"Answers true for the image-side step that replays the files recorded in changes/sent.json (GtLApplySentChangesAction)."

	^ false
]

{ #category : 'testing' }
GtLStartupAction >> isAgentConfigurationStep [
	"Answers true for an image-side step that writes into the agent folder (GtLWriteAgentConfigurationAction)."

	^ false
]

{ #category : 'accessing' }
GtLStartupAction >> isFatal [
	^ true
]

{ #category : 'running' }
GtLStartupAction >> noteBoundPortIn: aContext [
	"A step that started a service answers the port it bound as its output boundPorts, as a single-step run of the workbench image reads it."

	| aName |
	aName := self serviceName.
	aContext
		output: 'boundPorts'
		put: (Dictionary new
				at: aName
					put: (aContext target agentImageStartup status boundPorts at: aName);
				yourself)
]

{ #category : 'running' }
GtLStartupAction >> performIn: aContext [
	"A step of the startup operation (or of a single-step run) runs with the startup of its agent image, which its target holds: the run binds the services, logs and keeps what the step makes, as before."

	self runIn: aContext target agentImageStartup
]

{ #category : 'running' }
GtLStartupAction >> runIn: anAgentImageStartup [
	self subclassResponsibility
]

{ #category : 'testing' }
GtLStartupAction >> startsService: aName [
	^ false
]

{ #category : 'testing' }
GtLStartupAction >> writesBuiltInConfiguration [
	"Answers true for a step that writes the workbench's built-in configuration (hooks, settings keys, parts) in the agent image."

	^ false
]
