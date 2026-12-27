"
I am the package exporter of the examples' fake environment: I export each package as one small file, without serializing its code.

I stand for the {{gtClass:GtLPackageExporter}}, which writes the workbench packages an agent image loads at its start (the bootstrap export). My {{gtMethod:GtLFakePackageExporter>>#exportOf:}} answers the files and their digest as the real one does, so a Create in a memory workbench writes its export fast and its digest still follows the package names. I am the exporter of {{gtMethod:GtLWorkbenchExamples>>#fakeEnvironmentWithHome:host:}}; {{gtMethod:GtLWorkbenchAgentImageConfigurationExamples>>#bootstrapExportIsReusedWhileTheCodeIsUnchanged}} also uses me directly.
"
Class {
	#name : 'GtLFakePackageExporter',
	#superclass : 'GtLPackageExporter',
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
}

{ #category : 'exporting' }
GtLFakePackageExporter >> exportOf: thePackageNames [
	| theFiles |
	theFiles := (thePackageNames
			collect: [ :each | (each , '/package.st') -> ('Package { #name : ''' , each , ''' }') ])
			asOrderedDictionary.
	^ {theFiles.
		self digestOfFiles: theFiles}
]
