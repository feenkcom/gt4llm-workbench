"
I am the installation layout of {{gtClass:GtLExampleOtherHost}}, the client-shaped second host of the examples: Windows download names, but macOS's VM path.

I am a {{gtClass:GtLMacLayout}} with the Windows names of the release and the installer ({{gtMethod:GtLExampleOtherLayout>>#releasePlatformName}}, {{gtMethod:GtLExampleOtherLayout>>#installerTarget}}), so an example sees that downloads are named by the host. The VM path stays macOS's because the examples' fake installations are laid out as macOS's.
"
Class {
	#name : 'GtLExampleOtherLayout',
	#superclass : 'GtLMacLayout',
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
}

{ #category : 'names' }
GtLExampleOtherLayout >> installerTarget [
	^ 'x86_64-pc-windows-msvc'
]

{ #category : 'names' }
GtLExampleOtherLayout >> releasePlatformName [
	^ 'Windows-x86_64'
]
