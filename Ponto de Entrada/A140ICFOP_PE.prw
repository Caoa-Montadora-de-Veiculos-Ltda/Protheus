#INCLUDE 'Protheus.ch' 
#INCLUDE "FWMVCDEF.CH"         
#INCLUDE "FWCOMMAND.CH"         
/*
|-----------|-------------------------------------------------------------------------------------------------------
|Descrição 	|	Devido a algumas Notas de Devolução serem emitidas com a Tag _finNFe igual a 1 (Normal) 
|			|ao invés de 4 (Devolucao) 
|			|
|			|
|-----------|-------------------------------------------------------------------------------------------------------
|Observações| 	O ponto de entrada é avaliado antes dos parâmetros, portanto, se o ponto existir, os parâmetros
|			|são IGUINORADOS.( parâmetros MV_XMLCFPC, MV_XMLCFBN e MV_XMLCFDV.)
|			|Quando o finNFe for igual a 4, o tipo da nota deve ser N, B ou D.
|-----------|--------------------------------------------------------------------------------------------------------
|Retorno 	|cTipoNF = Tipo caracter contendo o tipo da nota a ser considerada, sendo:
|			|O = Bonificação
|			|B = Beneficiamento
|			|D = Devolução
|			|N = Normal
-------------------------------------------------------------------------------------------------------------------			
Programa Fonte MATA140I.PRW
*/

User Function A140ICFOP()
 
Local oXml       := PARAMIXB[1]
Local cTipoNF    := "N"
Local nX         := 1
Local aItens     := {}
Local cChvNFComp := ""

//Parametros que define o tipoo de entrada
Local cNFECFAP  := SuperGetMV("MV_XMLCFPC",.F.,"") 	// o sistema ignora o tipo CFOP e importa a nota como tipo Bonificação.
Local cNFECFBN  := SuperGetMV("MV_XMLCFBN",.F.,"")	// o sistema ignora o tipo CFOP e importa a nota como tipo Beneficiamento.
Local cNFECFDV  := SuperGetMV("MV_XMLCFDV",.F.,"")	// o sistema ignora o tipo CFOP e importa a nota como tipo Devolução.
Local cNFECFNO  := SuperGetMV("MV_XMLCFNO",.F.,"") 	// o sistema ignora o tipo CFOP e importa a nota como tipo Normal.

aItens := IIF(ValType(oXML:_InfNfe:_Det) == "O",{oXML:_InfNfe:_Det},oXML:_InfNfe:_Det)		 

//Verifica se tem a TAG _REFNFE no XML o qual ira definir se é devolução
If ValType(XmlChildEx(oXML:_INFNFE,"_IDE")) == "O"
	If ValType(XmlChildEx(oXML:_INFNFE:_IDE,"_NFREF")) == "O"
		If ValType(XmlChildEx(oXML:_INFNFE:_IDE:_NFREF,"_REFNFE")) == "O"
    		cChvNFComp := PadR(oXML:_INFNFE:_IDE:_NFREF:_REFNFE:TEXT,TamSX3("F1_CHVNFE")[1])
		Endif
	EndIf
EndIf

// Verifico o Tipo de Nota
If AllTrim(oXML:_InfNfe:_Ide:_finNFe:Text) == "1"
	cTipoNF := 'N'
ElseIf AllTrim(oXML:_InfNfe:_Ide:_finNFe:Text) == "2"
	cTipoNF := 'C'
ElseIf AllTrim(oXML:_InfNfe:_Ide:_finNFe:Text) == "4"
	cTipoNF := 'D'
EndIf
 // é necessario revalidar os parametros devido ao ponto de entrada cancelar a validação padrão dos parametros.
For nX := 1 To Len(aItens)
				
	If aItens[nX]:_PROD:_CFOP:TEXT $ cNFECFNO
		cTipoNF := "N"
		Exit
	ElseIf aItens[nX]:_PROD:_CFOP:TEXT $ cNFECFAP
		cTipoNF := "O"
        Exit
	ElseIf aItens[nX]:_PROD:_CFOP:TEXT $ cNFECFBN
		cTipoNF := "B"
        Exit
	ElseIf aItens[nX]:_PROD:_CFOP:TEXT $ cNFECFDV
        if !Empty(cChvNFComp)
            cTipoNF := "D"
        Else
    	    cTipoNF := "N"
        EndIf
        Exit
	EndIf
					
Next nX
 

Return cTipoNF
