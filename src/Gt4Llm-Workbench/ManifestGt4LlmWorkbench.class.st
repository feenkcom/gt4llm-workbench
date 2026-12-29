"
The Agent Workbench: work sessions, each one task with its own agent image and coding agent, kept under one root folder.

{{gtClass:GtLWorkbench}} is the root object and the API of the work sessions ({{gtClass:GtLWorkSession}}); {{gtClass:GtLWorkbenchActivation}} enables it in an image and answers the image's workbench ({{gtMethod:GtLWorkbenchActivation class>>#workbench}}). Only the workbench image that holds the root's lease ({{gtClass:GtLWorkbenchLease}}) writes under the root and runs operations on the sessions. The examples are in `Gt4Llm-Workbench-Examples`.
"
Class {
	#name : 'ManifestGt4LlmWorkbench',
	#superclass : 'PackageManifest',
	#category : 'Gt4Llm-Workbench-Manifest',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Manifest'
}
