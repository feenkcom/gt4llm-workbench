"
I am a writer of the agent configuration that renders a whole agent folder as it would without the workbench, for a client that has such code already.

A subclass implements {{gtMethod:GtLRenderedFolderConfigurationWriter>>#renderInto:context:}}, which writes the folder into an empty scratch folder of the session ({{gtMethod:GtLAgentConfigurationContext>>#scratchDirectory}}). I turn what it wrote into contributions with {{gtClass:GtLScratchFolderContributions}}: the keys of the settings files one by one, other files whole, with the scratch folder's path replaced by the agent folder's. So the client's rendering goes through the same plan as every writer, and never writes over the user's keys or another writer's.
"
Class {
	#name : 'GtLRenderedFolderConfigurationWriter',
	#superclass : 'GtLImageAgentConfigurationWriter',
	#category : 'Gt4Llm-Workbench-AgentImage-Agent',
	#package : 'Gt4Llm-Workbench-AgentImage',
	#tag : 'Agent'
}

{ #category : 'testing' }
GtLRenderedFolderConfigurationWriter class >> isAbstract [
	^ self == GtLRenderedFolderConfigurationWriter
]

{ #category : 'writing' }
GtLRenderedFolderConfigurationWriter >> contributionsIn: aContext [
	^ (GtLScratchFolderContributions origin: self label)
		render: [ :aDirectory | self renderInto: aDirectory context: aContext ]
		in: aContext scratchDirectory
		for: aContext agentFolder directory
]

{ #category : 'writing' }
GtLRenderedFolderConfigurationWriter >> renderInto: aDirectory context: aContext [
	"Writes the agent folder as I would write it alone, into aDirectory, an empty folder."

	^ self subclassResponsibility
]
