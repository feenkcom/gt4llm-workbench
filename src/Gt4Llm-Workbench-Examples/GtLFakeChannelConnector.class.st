"
I am the channel connector of the examples' fake environment: I connect control channels to the fake agent images.

I stand for the {{gtClass:GtLChannelConnector}}, which opens a PharoLink connection to an agent image. My {{gtMethod:GtLFakeChannelConnector>>#connectTo:kind:timeout:}} answers a {{gtClass:GtLFakeControlChannel}} on the {{gtClass:GtLFakeWorkbenchProcesses}} I share with the environment's port probe, and keeps it in {{gtMethod:GtLFakeChannelConnector>>#channels}} for the example to look at. {{gtMethod:GtLWorkbenchExamples>>#fakeEnvironmentWithHome:host:}} makes me with {{gtMethod:GtLFakeChannelConnector class>>#processes:}}, so every workbench example that talks to an agent image goes through me.
"
Class {
	#name : 'GtLFakeChannelConnector',
	#superclass : 'GtLChannelConnector',
	#instVars : [
		'processes',
		'channels'
	],
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
}

{ #category : 'instance creation' }
GtLFakeChannelConnector class >> processes: aFakeProcessService [
	^ self new setProcesses: aFakeProcessService
]

{ #category : 'accessing' }
GtLFakeChannelConnector >> channels [
	^ channels
]

{ #category : 'connecting' }
GtLFakeChannelConnector >> connectTo: aPort kind: aChannelKind timeout: aDuration [
	^ channels
		add: (GtLFakeControlChannel new
				setProcesses: processes;
				port: aPort;
				timeout: aDuration;
				connect;
				yourself)
]

{ #category : 'initialization' }
GtLFakeChannelConnector >> setProcesses: aFakeProcessService [
	processes := aFakeProcessService.
	channels := OrderedCollection new
]
