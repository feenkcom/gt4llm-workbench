"
I am a workbench activation in an image whose gt4llm has no session reading layer ({{gtPackage:Gt4Llm-AgentSessions}}), as on a Glamorous Toolkit older than the one the workbench requires.

I am a {{gtClass:GtLWorkbenchActivation}} whose {{gtMethod:GtLFakeOlderGtActivation>>#sessionLayerClassName}} names a class no image has, in place of {{gtClass:GtLSessionEntryReader}}, so the activation's check of the layer fails as on such a GT. Used by {{gtMethod:GtLWorkbenchActivationExamples>>#olderGlamorousToolkitRefusesTheActivation}}: every entry point refuses the activation and names the GT release it needs.
"
Class {
	#name : 'GtLFakeOlderGtActivation',
	#superclass : 'GtLWorkbenchActivation',
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
}

{ #category : 'accessing' }
GtLFakeOlderGtActivation >> sessionLayerClassName [
	^ #GtLSessionEntryReaderOfAnOlderGlamorousToolkit
]
