#Include "PROTHEUS.CH"
#Include "TOTVS.CH"
#INCLUDE "FWMVCDEF.CH"
#include "FILEIO.CH"
#INCLUDE "XMLXFUN.CH"

#DEFINE DIRLIDO "LIDO\"
#DEFINE DIRERRO "ERRO\"
#DEFINE DIRLIDOLNX "lido\"
#DEFINE DIRERROLNX "erro\"

/*
===========================================================================================
Programa.:              ZGFEF002
Autor....:              CAOA - Fagner Barreto
Data.....:              03/01/2022
Descricao / Objetivo:   Realiza a geração de documento de carga para documentos em que a 
                        contratação do frete foi realizada por terceiros
                        GAP571 - Alterar tabelas ZA8  e ZA9 para ZA8 e ZA9
===========================================================================================
*/
User Function ZGFEF002()
    Private __cMark   := GetMark()

	If IsBlind()
		Conout( "Chamada Job ZGFEF002 | " + Time() )
        
        //--Chamada da importação dos xmls
        U_zImport()

        //--Chamada da geração do doc. carga
        U_zProcAll()

	Else
		
        //--Chamada de tela
        zMontaBrw()

	EndIf

Return

/*
===========================================================================================
Programa.:              zMontaBrw
Autor....:              CAOA - Fagner Barreto
Data.....:              03/01/2022
Descricao / Objetivo:   Markbrowse para seleção dos registros para gerar doc carga    
===========================================================================================
*/
Static Function zMontaBrw()
    Private oMarkBrw  := Nil

    oMarkBrw := FWMarkBrowse():New()
    oMarkBrw:SetDescription("Doc. Carga Triangulação")
    oMarkBrw:SetAlias("ZA3")
    oMarkBrw:SetFieldMark( "ZA3_OK" )
    oMarkBrw:SetMark( __cMark, "ZA3", "ZA3_OK" )
    oMarkBrw:SetMenuDef('ZGFEF002')
    oMarkBrw:SetAllMark({|| zMarkAll( oMarkBrw, __cMark, "ZA3" ) }) // Ação ao marcar tudo
    oMarkBrw:AddLegend("ZA3_EDISIT == '1'", "BLUE"   	, "Importado"          ) // "Importado"
	oMarkBrw:AddLegend("ZA3_EDISIT == '2'", "YELLOW"	, "Importado com erro" ) // "Importado com erro"
	oMarkBrw:AddLegend("ZA3_EDISIT == '3'", "RED"    	, "Rejeitado"          ) // "Rejeitado"
	oMarkBrw:AddLegend("ZA3_EDISIT == '4'", "GREEN"	    , "Processado"         ) // "Processado"
    oMarkBrw:DisableReport()
    oMarkBrw:Activate()

    oMarkBrw:DeActivate()

Return

/*
===========================================================================================
Programa.:              MenuDef
Autor....:              CAOA - Fagner Barreto
Data.....:              
Descricao / Objetivo:   
===========================================================================================
*/
Static Function MenuDef()
Local aRotina := {}

	ADD OPTION aRotina TITLE "Importar"          ACTION "U_zImport()"       OPERATION 3 ACCESS 0 // "Importar"
	ADD OPTION aRotina TITLE "Alterar"           ACTION "VIEWDEF.ZGFEF002"  OPERATION 4 ACCESS 0 // "Alterar"
    ADD OPTION aRotina TITLE "Visualizar"        ACTION "VIEWDEF.ZGFEF002"  OPERATION 2 ACCESS 0 // "Visualizar"
	ADD OPTION aRotina TITLE "Processar"         ACTION "U_zProcMark()"     OPERATION 4 ACCESS 0 // "Processar"
    ADD OPTION aRotina TITLE "Processar todos"   ACTION "U_zProcAll()"      OPERATION 4 ACCESS 0 // "Processar todos"
	ADD OPTION aRotina TITLE "Excluir"           ACTION "VIEWDEF.ZGFEF002"  OPERATION 5 ACCESS 0 // "Excluir"
	ADD OPTION aRotina TITLE "Exc. Selecionados" ACTION "U_zExclMark()"     OPERATION 5 ACCESS 0 // "Excluir Todos"

Return aRotina

/*
===========================================================================================
Programa.:              ModelDef
Autor....:              CAOA - Fagner Barreto
Data.....:              
Descricao / Objetivo:   
===========================================================================================
*/
Static Function ModelDef()
	Local oModel
	Local oStructZA3 := FWFormStruct(1, "ZA3")
	Local oStructZA7 := FWFormStruct(1, "ZA7")
	Local oStructZA8 := FWFormStruct(1, "ZA8")
	Local oStructZA9 := FWFormStruct(1, "ZA9")

	oModel := MPFormModel():New("ZF002MDL",/*bPre*/, {|oModel| zVldModel(oModel) },/*bCommit*/,/*bCancel*/) 

	oModel:AddFields("ZGFEF002_ZA3", Nil, oStructZA3, /*bPre*/ ,/**/,/*bLoad*/)
	oModel:SetPrimaryKey({"ZA3_FILIAL" , "ZA3_CDTPDC" , "ZA3_EMISDC" , "ZA3_SERDC" , "ZA3_NRDC" })

	oModel:AddGrid("ZGFEF002_ZA7","ZGFEF002_ZA3", oStructZA7,/*bLinePre*/,/*{|oMod| If(IsInCallStack("GFEA044"),If(lCopy,.T.,GF44_ZA7PS(oMod)),GF44_ZA7PS(oMod))}*/,,/*bPre*/,/*bPost*/,/*bLoad*/)
	oModel:SetRelation("ZGFEF002_ZA7",{{"ZA7_FILIAL","xFilial('ZA7')"},{"ZA7_CDTPDC","ZA3_CDTPDC"},{"ZA7_EMISDC","ZA3_EMISDC"},{"ZA7_SERDC","ZA3_SERDC"},{"ZA7_NRDC","ZA3_NRDC"}},"ZA7_FILIAL+ZA7_CDTPDC+ZA7_EMISDC+ZA7_SERDC+ZA7_NRDC+ZA7_SEQ")
	
    oModelZA7 = oModel:GetModel("ZGFEF002_ZA7")
	oModelZA7:SetUniqueLine({"ZA7_SEQ"})
	oModelZA7:SetDescription("dos itens do documento de carga ")

	oModel:AddGrid("ZGFEF002_ZA8","ZGFEF002_ZA3", oStructZA8,/*bLinePre*/,/*{|oMod| GFE44PSZA8(oMod)}*/,/*bPre*/,/*bPost*/,/*bLoad*/)
	oModel:SetRelation("ZGFEF002_ZA8",{{"ZA8_FILIAL","xFilial('ZA8')"},{"ZA8_CDTPDC","ZA3_CDTPDC"},{"ZA8_EMISDC","ZA3_EMISDC"},{"ZA8_SERDC","ZA3_SERDC"},{"ZA8_NRDC","ZA3_NRDC"}},"ZA8_FILIAL+ZA8_CDTPDC+ZA8_EMISDC+ZA8_SERDC+ZA8_NRDC")
	oModelZA8 = oModel:GetModel("ZGFEF002_ZA8")
	oModelZA8:SetUniqueLine({"ZA8_CDUNIT"})
	oModelZA8:SetDescription("Unitizadores")
	oModelZA8:SetDelAllLine(.T.)

	oModel:SetOptional("ZGFEF002_ZA8", .T. )

	oModel:AddGrid("ZGFEF002_ZA9","ZGFEF002_ZA3", oStructZA9, ,/*{|oMod| If(IsInCallStack("GFEA044"), If(lCopy,.T.,GF44_ZA9PS(oMod)), GF44_ZA9PS(oMod))}*/,/*bPre*/,/*bPost*/,/*bLoad*/)
	oModel:SetRelation("ZGFEF002_ZA9",{{"ZA9_FILIAL","xFilial('ZA9')"},{"ZA9_CDTPDC","ZA3_CDTPDC"},{"ZA9_EMISDC","ZA3_EMISDC"},{"ZA9_SERDC","ZA3_SERDC"},{"ZA9_NRDC","ZA3_NRDC"}},"ZA9_FILIAL+ZA9_CDTPDC+ZA9_EMISDC+ZA9_SERDC+ZA9_NRDC")
	oModelZA9 = oModel:GetModel("ZGFEF002_ZA9")
	oModelZA9:SetUniqueLine({"ZA9_SEQ"})
	oModelZA9:SetDescription("Trechos do documento de carga")

Return oModel

/*
===========================================================================================
Programa.:              ViewDef
Autor....:              CAOA - Fagner Barreto
Data.....:              
Descricao / Objetivo:   
===========================================================================================
*/
Static Function ViewDef()
	Local oModel 		:= ModelDef() //FWLoadModel("ZF002MDL")
	Local oView 		:= Nil
	Local oStructZA3	:= FWFormStruct(2,"ZA3")
	Local oStructZA7 	:= FWFormStruct(2,"ZA7")
	Local oStructZA8 	:= FWFormStruct(2,"ZA8")
	Local oStructZA9 	:= FWFormStruct(2,"ZA9")

	oView := FWFormView():New()
	oView:SetModel(oModel)
	oView:AddField( "ZGFEF002_ZA3" , oStructZA3 )

	oView:AddGrid( "ZGFEF002_ZA7" , oStructZA7)
	oStructZA7:RemoveField("ZA7_FILIAL")
	oStructZA7:RemoveField("ZA7_CDTPDC")
	oStructZA7:RemoveField("ZA7_EMISDC")
	oStructZA7:RemoveField("ZA7_SERDC")
	oStructZA7:RemoveField("ZA7_NRDC")

	oView:AddIncrementField("ZGFEF002_ZA7","ZA7_SEQ")

	oView:AddGrid( "ZGFEF002_ZA8" , oStructZA8)
	oStructZA8:RemoveField("ZA8_FILIAL")
	oStructZA8:RemoveField("ZA8_CDTPDC")
	oStructZA8:RemoveField("ZA8_EMISDC")
	oStructZA8:RemoveField("ZA8_SERDC")
	oStructZA8:RemoveField("ZA8_NRDC")

	oView:AddGrid( "ZGFEF002_ZA9" , oStructZA9)
	oStructZA9:RemoveField("ZA9_FILIAL")
	oStructZA9:RemoveField("ZA9_CDTPDC")
	oStructZA9:RemoveField("ZA9_EMISDC")
	oStructZA9:RemoveField("ZA9_SERDC")
	oStructZA9:RemoveField("ZA9_NRDC")

	oView:CreateHorizontalBox( "MASTER" , 55)
	oView:CreateHorizontalBox( "DETAIL" , 45)

	oView:CreateFolder("IDFOLDER","DETAIL")
	oView:AddSheet("IDFOLDER","IDSHEET01","Itens")
	oView:AddSheet("IDFOLDER","IDSHEET02","Unitizadores")
	oView:AddSheet("IDFOLDER","IDSHEET03","Trechos")

	oView:CreateHorizontalBox( "DETAIL_ZA7"  , 100,,,"IDFOLDER","IDSHEET01" )
	oView:CreateHorizontalBox( "DETAIL_ZA8"  , 100,,,"IDFOLDER","IDSHEET02" )
	oView:CreateHorizontalBox( "DETAIL_ZA9"  , 100,,,"IDFOLDER","IDSHEET03" )

	oView:SetOwnerView( "ZGFEF002_ZA3" , "MASTER" )
	oView:SetOwnerView( "ZGFEF002_ZA7" , "DETAIL_ZA7" )
	oView:SetOwnerView( "ZGFEF002_ZA8" , "DETAIL_ZA8" )
	oView:SetOwnerView( "ZGFEF002_ZA9" , "DETAIL_ZA9" )

	oView:AddIncrementField("ZGFEF002_ZA9","ZA9_SEQ")

Return oView

/*
===========================================================================================
Programa.:              zImport
Autor....:              CAOA - Fagner Barreto
Data.....:              03/01/2022
Descricao / Objetivo:   Aciona a importação dos arquivos XML
===========================================================================================
*/
//Static Function zImport()
User Function zImport()

    If IsBlind()
		zImpArqXML()
	Else
		Processa({|| zImpArqXML()},"Importando arquivos", "")
	EndIf

Return

/*
===========================================================================================
Programa.:              zProcAll
Autor....:              CAOA - Fagner Barreto
Data.....:              
Descricao / Objetivo:   Processa todos os registros independente de marcações 
===========================================================================================
*/
//Static Function zProcAll()
User Function zProcAll()
    Local cAliasQry := GetNextAlias()
    Local cWhere    := ""

    Private __cErrDoc := ""

    If IsBlind()
        //--Se via Job processa somente os arquivos importados, isso porque arquivos com erro serão tratados manualmente
		cWhere :=  " ZA3.ZA3_EDISIT = '1'" 
	Else
        //--Se via browse processa todos os arquivos com exceção dos ja processados
		cWhere :=  " ZA3.ZA3_EDISIT <> '4'" 
	EndIf
	
    cWhere := "%"+cWhere+"%"

    BeginSql Alias cAliasQry
        SELECT ZA3_CDTPDC, ZA3_EMISDC, ZA3_SERDC, ZA3_NRDC, R_E_C_N_O_ AS RECZA3
        FROM %Table:ZA3% ZA3
        WHERE ZA3.ZA3_FILIAL = %xFilial:ZA3%
        AND %Exp:cWhere%  
        AND ZA3.%NotDel%
    EndSql

    (cAliasQry)->( DbGoTop() )
    If (cAliasQry)->( !Eof() )
        While (cAliasQry)->( !Eof() )
            If !( zCargaDoc((cAliasQry)->ZA3_CDTPDC, (cAliasQry)->ZA3_EMISDC, (cAliasQry)->ZA3_SERDC, (cAliasQry)->ZA3_NRDC) )

                DbGoTo( (cAliasQry)->RECZA3 )
                RecLock("ZA3", .F.)
                ZA3->ZA3_EDISIT := '3'
                ZA3->ZA3_EDIMSG := __cErrDoc
                ZA3->( MsUnlock() )
            
            Else

                DbGoTo( (cAliasQry)->RECZA3 )
                RecLock("ZA3", .F.)
                ZA3->ZA3_EDISIT := '4'
                ZA3->ZA3_EDIMSG := __cErrDoc
                ZA3->( MsUnlock() )

            EndIf

            (cAliasQry)->( DbSkip() )
        EndDo
    EndIf

    (cAliasQry)->( DbCloseArea() )

Return

/*
===========================================================================================
Programa.:              zImpArqXML
Autor....:              CAOA - Fagner Barreto
Data.....:              
Descricao / Objetivo:   Importa arquivo XML e aciona a gravação nas tabelas auxiliares
===========================================================================================
*/
Static Function zImpArqXML()
    Local lContinua := .T.
    Local lIsLinux  := IsSrvUnix()
    Local aErros    := {}
    Local cDirXML   := ""
    Local cDirLido  := ""
    Local cDirErro  := ""
    Local nCont     := 0
    Local oXML      := Nil

    //Verifica e cria, se necessÃ¡rio, a estrutura de diretÃ³rios
    cDirXML := zRemBarra( AllTrim( GetNewPar("CMV_XMLTRG", "XMLTRIANG\") ) )

    If Empty(cDirXML) .And. IsBlind()
        Help( ,, "CaoaTec",, "Nao foi especificado um diretorio para importacao no parametro " , 1, 0)
        lContinua := .F.
    EndIF

    If lContinua
        cDirLido  := cDirXML + If(lIsLinux, DIRLIDOLNX, DIRLIDO)
        cDirErro  := cDirXML + If(lIsLinux, DIRERROLNX, DIRERRO)

        If !zCriaArq(cDirXML)
            lContinua := .F.
        EndIf
        If !zCriaArq(cDirLido)
            lcontinua := .F.
        EndIf
        If !zCriaArq(cDirErro)
            lContinua := .F.
        EndIf

        If lContinua
            aDirImpor := DIRECTORY(Alltrim(cDirXML) + "*.XML" ) //--Retorna xmls contidos no diretorio
            If Len(aDirImpor) < 1
                If !IsBlind()
                    Help( ,, "CaoaTec",, "Nao foram encontrados arquivos XML no diretorio " + cDirXML + "." , 1, 0)
                EndIf
                lContinua := .F.
            Endif
        EndIf
    EndIf

	If lContinua
		cDirXML  := AllTrim(cDirXML)
		cDirLido := AllTrim(cDirLido)
		cDirErro := AllTrim(cDirErro)

		If !IsBlind()
			ProcRegua(0)
		EndIf

		For nCont := 1 to Len(aDirImpor)
			cXMLArq := cDirXML + aDirImpor[nCont][1]

            oXML := Nil

			//SÃ³ retornarÃ¡ falso quando o arquivo for invÃ¡lido
			If zParserXML(cXMLArq,@aErros,cDirLido,cDirErro, @oXML)

                If zGeraAux(oXML, cXMLArq)

                    zMoveArq(cXMLArq, cDirLido + aDirImpor[nCont][1])

                Else

                    zMoveArq(cXMLArq, cDirErro + aDirImpor[nCont][1])

                EndIf

            Else
                zMoveArq(cXMLArq, cDirErro + aDirImpor[nCont][1])
			EndIf

			If !IsBlind()
				IncProc(aDirImpor[nCont][1])
			EndIf

		Next nCont

		If !IsBlind() .And. !Empty(aErros)
        
			For nCont := 1 To Len(aErros)
                Help( ,, "CaoaTec",, "Arquivo: " + aErros[nCont][1] + CRLF + aErros[nCont][2] , 1, 0)
				//GFEResult:AddErro(Replicate("-",50) + CRLF)
			Next nCont

            Help( ,, "CaoaTec",, "Ocorreram erros na importaÃ§Ã£o de um ou mais arquivos. PossÃ­veis motivos:" + CRLF + "- Erros nos arquivos XML;" + CRLF + "- Arquivos incompatÃ­veis com o formato XML;" + CRLF + "- Chave de CTE jÃ¡ importada/processada." + CRLF , 1, 0)
			//GFEResult:Show("ImportaÃ§Ã£o de arquivos Ct-e", "Arquivos", "Erros", "Clique no botÃ£o 'Erros' para mais detalhes.")
		EndIf
	EndIf
Return

/*
===========================================================================================
Programa.:              zCriaArq
Autor....:              CAOA - Fagner Barreto
Data.....:              
Descricao / Objetivo:   Verificar se diretorio existe, se não existir, efetua a criação  
===========================================================================================
*/
Static Function zCriaArq(cDir)
Local lRet := .T.

	If !ExistDir(cDir)
        //--Cria diretorio
		If MakeDir(cDir) <> 0
			//	Help( ,, 'HELP',, "NÃ£o foi possÃ­vel criar diretÃ³rio " + cDir + " (Erro " + cValToChar(FError()) + ").",1,0)
            Help( ,, "CaoaTec",, "Nao foi possivel criar diretorio "  + cDir + " (Erro " + cValToChar(FError()) + ")." , 1, 0)
			lRet := .F.
		EndIf
	EndIf
Return lRet

/*
===========================================================================================
Programa.:              zMoveArq
Autor....:              CAOA - Fagner Barreto
Data.....:              
Descricao / Objetivo:   Move arquivos entre pastas  
===========================================================================================
*/
Static Function zMoveArq(cOrigem, cDestino)
    Local nFError := 1

	Copy File &(cOrigem) To &(cDestino)

	nFError := FError()
	If nFError == nil
		nFError := 1
	EndIf

	If nFError <> 0
        Conout('Erro ao copiar arquivo (' + Alltrim(STR(nFError)) + ') ')
	Else

		If File(cDestino)
            Conout('Arquivo ' + cDestino + ' encontrado.')
		Else
            Conout('Arquivo ' + cDestino + ' não encontrado.')
		EndIf

		If FErase(cOrigem) == -1
            Conout('Erro ao excluir arquivo (' + STR(FERROR()) + ') ' + GFERetFError(FError()) + '.')
		Else
            Conout('Exclusão efetuada com sucesso.')
		EndIf

	EndIf

Return

/*
===========================================================================================
Programa.:              zParserXML
Autor....:              CAOA - Fagner Barreto
Data.....:              
Descricao / Objetivo:   Realiza parser no arquivo XML  
===========================================================================================
*/
Static Function zParserXML(cXMLFile,aErros,cDirLido,cDirErro,oXML)
Local lRet      := .T.
Local cError    := ""
Local cWarning  := ""
Local nHandle   := 0

Default aErros    := {}
Default oXML      := Nil
Private cBuffer   := ''
Private nSize     := 0

	nHandle := FOpen(cXMLFile,FO_READ+FO_SHARED) //Parametros: Arquivo, Leitura - Escrita, Servidor
	If nHandle < 0
		cError := str(FError())
		aAdd(aErros,{cXMLFile,"Erro ao abrir arquivo: ( " + cError + CHR(13)+CHR(10), ")" + GFERetFError(FError())})
		lRet := .F.
	EndIf

	If lRet
		nSize := FSeek(nHandle,FS_SET,FS_END)
		FSeek(nHandle,0)
		FRead(nHandle,@cBuffer,nSize)

		oXML  := XmlParser( cBuffer , "_", @cError, @cWarning)
		FClose(nHandle)
		nHandle   := -1

		If ValType(XmlChildEx(oXML,"_NFEPROC")) == "O"
			
            If !(ValType(XmlChildEx(oXML:_nfeProc:_NFe:_infNfe:_Transp,"_MODFRETE")) == "O")
                
				cError := 'Esta rotina só permite a importação de NFe com modalidade de frete igual a 2 = Contratação do Frete por conta de Terceiros'

				aAdd(aErros,{cXMLFile,"Erro >> Arquivo: " + cError + CHR(13)+CHR(10), ""})
				lRet := .F.
			EndIf
        
        Else
            Help( ,, "CaoaTec",, 'Esta rotina só permite a importação de NF-e' , 1, 0)
            lRet := .F.
		EndIf
		
	EndIf

Return lRet

/*
===========================================================================================
Programa.:              zGeraAux
Autor....:              CAOA - Fagner Barreto
Data.....:              03/01/2022
Descricao / Objetivo:   Leitura do arquivo XML e gravação das tabelas auxiliares
===========================================================================================
*/
Static Function zGeraAux(oXML, cXMLArq)
    Local lRet          := .T.
    Local nI            := 0
    Local cCodEmit      := ""
    Local cCodDest      := ""
    Local cCodTransp    := ""
    Local nQtdVol       := 0
    Local nSomaVol      := 0
    Local cAliasQry     := Nil
    Local dDtEmis       := ctod('  /  /  ')
    Local nValItem      := 0
    Local nValICMS      := 0
    Local nValIPI       := 0
    Local nValFCP       := 0
    Local cCNPJTrp      := ""

    Private cMsgErro    := ""

    If oXML:_nfeProc:_NFe:_infNFe:_Transp:_modFrete:TEXT == "2" //-- 2 --> Contratação do Frete por conta de Terceiros

        //--Ativação das workareas
        GU3->( DbSetOrder(11) )
        ZA3->( DbSetOrder(1) )
        ZA7->( DbSetOrder(1) )
        ZA8->( DbSetOrder(1) )
        ZA9->( DbSetOrder(1) )
        
        If GU3->( DbSeek( FWxFilial("GU3") + oXML:_nfeProc:_NFe:_infNFe:_emit:_CNPJ:TEXT ))
            cCodEmit := GU3->GU3_CDEMIT

            //--Alteração necessaria para inclusão do documento de carga
            If GU3->GU3_EMFIL <> '1'
                RecLock("GU3", .F.)
                GU3->GU3_EMFIL := '1'
                GU3->( MsUnLock() )
            EndIf
        Else

            //--Efetua cadastro do fornecedor
            If zIncluiSA2(oXML)

                If GU3->( DbSeek( FWxFilial("GU3") + oXML:_nfeProc:_NFe:_infNFe:_emit:_CNPJ:TEXT ))
                    cCodEmit := GU3->GU3_CDEMIT

                    //--Alteração necessaria para inclusão do documento de carga
                    If GU3->GU3_EMFIL <> '1'
                        RecLock("GU3", .F.)
                        GU3->GU3_EMFIL := '1'
                        GU3->( MsUnLock() )
                    EndIf

                Else
                    cMsgErro += "Emitente CNPJ: " + oXML:_nfeProc:_NFe:_infNFe:_emit:_CNPJ:TEXT + " Não localizado no cadastro de emitentes!"
                    //lRet := .F.
                EndIf

            EndIf

        EndIf


        If GU3->( DbSeek( FWxFilial("GU3") + oXML:_nfeProc:_NFe:_infNFe:_dest:_CNPJ:TEXT ))
            cCodDest := GU3->GU3_CDEMIT
        Else
            
            //--Efetua cadastro de cliente
            If zIncluiSA1(oXML)

                If GU3->( DbSeek( FWxFilial("GU3") + oXML:_nfeProc:_NFe:_infNFe:_dest:_CNPJ:TEXT ))
                    cCodDest := GU3->GU3_CDEMIT 
                Else
                    cMsgErro += "Destinatario CNPJ: " + oXML:_nfeProc:_NFe:_infNFe:_dest:_CNPJ:TEXT + " Não localizado no cadastro de emitentes!"
                    //lRet := .F.
                EndIf

            EndIf

        EndIf

        If ValType( XmlChildEx(oXML:_nfeProc:_NFe:_infNfe:_transp,"_TRANSPORTA") ) == "O"
            //--Se não constar CNPJ da transportadora, utiliza o da RG LOG
            cCNPJTrp  := IIF(   Empty( oXML:_nfeProc:_NFe:_infNFe:_transp:_transporta:_CNPJ:TEXT ),;
                                "10213051001399", oXML:_nfeProc:_NFe:_infNFe:_transp:_transporta:_CNPJ:TEXT )

        Else
            cMsgErro += "Transportador não informado no arquivo XML!"
        EndIf

        cAliasQry := GetNextAlias()
        BeginSql Alias cAliasQry
            SELECT GU3_CDEMIT
            FROM %Table:GU3% GU3
            WHERE GU3.GU3_FILIAL = %xFilial:GU3%
            AND GU3.GU3_IDFED = %Exp:cCNPJTrp%
            AND GU3.GU3_TRANSP = '1'
            AND GU3.%NotDel%
        EndSql

        If (cAliasQry)->( !Eof() )
            cCodTransp := (cAliasQry)->GU3_CDEMIT
        Else
            cMsgErro += "Transportadora CNPJ: " + cCNPJTrp + " Não localizada no cadastro de emitentes!"
        EndIf

        (cAliasQry)->( DbCloseArea() )

        cNota  := PadL( oXML:_nfeProc:_NFe:_InfNfe:_ide:_nNF:TEXT, TamSX3("F2_DOC")[1], "0" )
        cSerie := oXML:_nfeProc:_NFe:_InfNfe:_ide:_serie:TEXT

        cAliasQry := GetNextAlias()
        BeginSql Alias cAliasQry
            SELECT 1
            FROM %Table:ZA3% ZA3
            WHERE ZA3.ZA3_FILIAL = %xFilial:ZA3%
            AND ZA3.ZA3_CDTPDC = %Exp:'TRG'% 
            AND ZA3.ZA3_EMISDC = %Exp:cCodEmit% 
            AND ZA3.ZA3_SERDC = %Exp:cSerie% 
            AND ZA3.ZA3_NRDC = %Exp:cNota% 
            AND ZA3.%NotDel%
        EndSql

        (cAliasQry)->( DbGoTop() )
        If (cAliasQry)->( Eof() )

            Begin Transaction

                if ValType(oXML:_nfeProc:_NFe:_infNFe:_transp:_vol) == 'A'

                    For nI := 1 to Len(oXML:_nfeProc:_NFe:_infNFe:_transp:_vol)

                        If ValType(XmlChildEx(oXML:_nfeProc:_NFe:_infNFe:_transp:_vol[nI],"_qVol")) == "O"
                            nQtdVol := Val(oXML:_nfeProc:_NFe:_infNFe:_transp:_vol[nI]:_qVol:TEXT)
                        Else
                            nQtdVol := 1
                        EndIf

                        //--Similar a GWB - UNITIZADORES DO DOCTO DE CARGA
                        RecLock("ZA8", .T.)
                        ZA8->ZA8_FILIAL :=  FWxFilial("ZA8")
                        ZA8->ZA8_CDTPDC :=  'TRG'                                                                                                       
                        ZA8->ZA8_EMISDC :=  cCodEmit            
                        ZA8->ZA8_SERDC  :=  cSerie          
                        ZA8->ZA8_NRDC   :=  cNota           
                        ZA8->ZA8_CDUNIT :=  'VOLUME'          
                        ZA8->ZA8_QTDE   :=  nQtdVol
                        ZA8->( MsUnLock() )

                        nSomaVol := nSomaVol + nQtdVol

                    Next

                Else

                    If ValType(XmlChildEx(oXML:_nfeProc:_NFe:_infNFe:_transp:_vol,"_qVol")) == "O"
                        nQtdVol := Val(oXML:_nfeProc:_NFe:_infNFe:_transp:_vol:_qVol:TEXT)
                    Else
                        nQtdVol := 1
                    EndIf

                    //--Similar a GWB - UNITIZADORES DO DOCTO DE CARGA
                    RecLock("ZA8", .T.)
                    ZA8->ZA8_FILIAL := FWxFilial("ZA8")
                    ZA8->ZA8_CDTPDC := 'TRG'                                                                                                       
                    ZA8->ZA8_EMISDC := cCodEmit            
                    ZA8->ZA8_SERDC  := cSerie          
                    ZA8->ZA8_NRDC   := cNota           
                    ZA8->ZA8_CDUNIT := 'VOLUME'         
                    ZA8->ZA8_QTDE   := nQtdVol
                    ZA8->( MsUnLock() )

                    nSomaVol := nSomaVol + nQtdVol

                EndIf

                if ValType(oXML:_nfeProc:_NFe:_InfNfe:_Det) == 'A'

                    For nI := 1 to Len(oXML:_nfeProc:_NFe:_InfNfe:_Det)

                        nValItem    := 0
                        nValICMS    := 0
                        nValIPI     := 0
                        nValFCP     := 0

                        If ValType(XmlChildEx(oXML:_nfeProc:_NFe:_InfNfe:_Det[nI]:_imposto,"_ICMS")) == "O"
                            If ValType(XmlChildEx(oXML:_nfeProc:_NFe:_InfNfe:_Det[nI]:_imposto:_ICMS,"_ICMS10")) == "O"
                                nValICMS := Val(oXML:_nfeProc:_NFe:_InfNfe:_Det[nI]:_imposto:_ICMS:_ICMS10:_vICMSST:TEXT)
                                If ValType(XmlChildEx(oXML:_nfeProc:_NFe:_InfNfe:_Det[nI]:_imposto:_ICMS:_ICMS10,"_VFCPST")) == "O"
                                    nValFCP  := Val(oXML:_nfeProc:_NFe:_InfNfe:_Det[nI]:_imposto:_ICMS:_ICMS10:_vFCPST:TEXT)
                                EndIf
                            EndIf
                        EndIf

                        If ValType(XmlChildEx(oXML:_nfeProc:_NFe:_InfNfe:_Det[nI]:_imposto,"_IPI")) == "O"
                            nValIPI := Val(oXML:_nfeProc:_NFe:_InfNfe:_Det[nI]:_imposto:_IPI:_IPITrib:_vIPI:TEXT)
                        EndIf

                        nValItem := Val(oXML:_nfeProc:_NFe:_InfNfe:_Det[nI]:_prod:_vProd:TEXT)

                        //--Similar a GW8 - ITENS DO DOCUMENTO DE CARGA
                        RecLock("ZA7", .T.)
                        ZA7->ZA7_FILIAL := FWxFilial("ZA7")                                                 
                        ZA7->ZA7_CDTPDC := 'TRG'                                                                                              
                        ZA7->ZA7_EMISDC := cCodEmit                                               
                        ZA7->ZA7_SERDC  := cSerie          
                        ZA7->ZA7_NRDC   := cNota           
                        ZA7->ZA7_SEQ    := strzero(nI, 5)           
                        ZA7->ZA7_ITEM   := oXML:_nfeProc:_NFe:_InfNfe:_Det[nI]:_prod:_cProd:TEXT                  
                        ZA7->ZA7_DSITEM := oXML:_nfeProc:_NFe:_InfNfe:_Det[nI]:_prod:_xProd:TEXT     
                        ZA7->ZA7_QTDE   := Val(oXML:_nfeProc:_NFe:_InfNfe:_Det[nI]:_prod:_qCom:TEXT)
                        ZA7->ZA7_VALOR  := nValItem + nValICMS + nValIPI + nValFCP
                        //ZA7->ZA7_RATEIO  := '1'             
                        //ZA7->ZA7_TRIBP   := '1' 
                        ZA7->( MsUnLock() )

                    Next
                    
                Else

                    nValItem    := 0
                    nValICMS    := 0
                    nValIPI     := 0
                    nValFCP     := 0

                    If ValType(XmlChildEx(oXML:_nfeProc:_NFe:_InfNfe:_Det:_imposto,"_ICMS")) == "O"
                        If ValType(XmlChildEx(oXML:_nfeProc:_NFe:_InfNfe:_Det:_imposto:_ICMS,"_ICMS10")) == "O"
                            nValICMS := Val(oXML:_nfeProc:_NFe:_InfNfe:_Det:_imposto:_ICMS:_ICMS10:_vICMSST:TEXT)
                            If ValType(XmlChildEx(oXML:_nfeProc:_NFe:_InfNfe:_Det:_imposto:_ICMS:_ICMS10,"_VFCPST")) == "O"
                                nValFCP  := Val(oXML:_nfeProc:_NFe:_InfNfe:_Det:_imposto:_ICMS:_ICMS10:_vFCPST:TEXT)
                            EndIf
                        EndIf
                    EndIf

                    If ValType(XmlChildEx(oXML:_nfeProc:_NFe:_InfNfe:_Det:_imposto,"_IPI")) == "O"
                        nValIPI := Val(oXML:_nfeProc:_NFe:_InfNfe:_Det:_imposto:_IPI:_IPITrib:_vIPI:TEXT)
                    EndIf

                    nValItem := Val(oXML:_nfeProc:_NFe:_InfNfe:_Det:_prod:_vProd:TEXT)

                    //--Similar a GW8 - ITENS DO DOCUMENTO DE CARGA
                    RecLock("ZA7", .T.)
                    ZA7->ZA7_FILIAL := FWxFilial("ZA7")                                                    
                    ZA7->ZA7_CDTPDC := 'TRG'                                                                                                    
                    ZA7->ZA7_EMISDC := cCodEmit                                                     
                    ZA7->ZA7_SERDC  := cSerie          
                    ZA7->ZA7_NRDC   := cNota           
                    ZA7->ZA7_SEQ    := strzero(1, 5)                 
                    ZA7->ZA7_ITEM   := oXML:_nfeProc:_NFe:_InfNfe:_Det:_prod:_cProd:TEXT                        
                    ZA7->ZA7_DSITEM := oXML:_nfeProc:_NFe:_InfNfe:_Det:_prod:_xProd:TEXT
                    ZA7->ZA7_QTDE   := Val(oXML:_nfeProc:_NFe:_InfNfe:_Det:_prod:_qCom:TEXT)
                    ZA7->ZA7_VALOR  := nValItem + nValICMS + nValIPI + nValFCP
                    //ZA7->ZA7_RATEIO := '1'               
                    //ZA7->ZA7_TRIBP  := '1'
                    ZA7->( MsUnLock() )

                EndIf

                dDtEmis := ctod(substr(oXML:_nfeProc:_NFe:_InfNfe:_ide:_dhEmi:TEXT,9,2)+'/'+;
                            substr(oXML:_nfeProc:_NFe:_InfNfe:_ide:_dhEmi:TEXT,6,2)+'/'+;
                            substr(oXML:_nfeProc:_NFe:_InfNfe:_ide:_dhEmi:TEXT,1,4))

                //--Similar a GW1 - DOCUMENTOS DE CARGA
                RecLock("ZA3", .T.)
                ZA3->ZA3_FILIAL := FWxFilial("ZA3")
                ZA3->ZA3_CDTPDC := 'TRG'        //--Definido na MIT044                                                                                     
                ZA3->ZA3_EMISDC := cCodEmit                                              
                ZA3->ZA3_DTEMIS := dDtEmis
                ZA3->ZA3_NRDC   := cNota 
                ZA3->ZA3_SERDC  := cSerie
                ZA3->ZA3_SIT    := '3'  //-- Liberado
                ZA3->ZA3_CDREM  := cCodEmit                
                ZA3->ZA3_CDDEST := cCodDest
                ZA3->ZA3_TPFRET := '5' //-- Consignado                
                ZA3->ZA3_DTIMPL := Date() 
                ZA3->ZA3_HRIMPL := LEFT( TIME(),5)
                ZA3->ZA3_QTVOL  := nSomaVol        
                ZA3->ZA3_DSESP  := 'VOLUME'          
                ZA3->ZA3_DANFE  := oXML:_nfeProc:_protNFe:_infProt:_chNFe:TEXT
                ZA3->ZA3_EDIARQ := SubStr(cXMLArq, At("\", cXMLArq ) + 1 )

                If Empty( cMsgErro )
                    ZA3->ZA3_EDISIT := '1'
                Else 
                    ZA3->ZA3_EDISIT := '2'
                    ZA3->ZA3_EDIMSG := cMsgErro
                EndIf

                ZA3->( MsUnLock() )

                //--Similar a GWU - TRECHOS DO ITINERARIO
                RecLock("ZA9", .T.)
                ZA9->ZA9_FILIAL := FWxFilial("ZA9")
                ZA9->ZA9_CDTPDC := 'TRG'                                                                                                    
                ZA9->ZA9_EMISDC := cCodEmit         
                ZA9->ZA9_SEQ    := '01'     
                ZA9->ZA9_SERDC  := cSerie          
                ZA9->ZA9_NRDC   := cNota           
                ZA9->ZA9_CDTRP  := cCodTransp                    
                ZA9->ZA9_NRCIDD := oXML:_nfeProc:_NFe:_infNFe:_dest:_enderDest:_cMun:TEXT
                //ZA9->ZA9_PAGAR  := '1'         
                ZA9->ZA9_CDCLFR := 'RODO'      
                ZA9->ZA9_CDTPOP := 'TRIANGULA'
                ZA9->( MsUnLock() )                                    

            End Transaction

        Else
            Help( ,, "CaoaTec",, "XML já processado anteriormente e portanto não será importado!" , 1, 0)
            lRet := .F.
        EndIf    
    Else
        Help( ,, "CaoaTec",, "O tipo de contratação do frete deve ser 'Por conta de Terceiros'. XML não será importado!" , 1, 0)
        lRet := .F.
    EndIf

    If ( Select(cAliasQry) <> 0 )
        dbSelectArea(cAliasQry)
        (cAliasQry)->( DbCloseArea() )
    EndIf

Return lRet

/*
===========================================================================================
Programa.:              zProcMark
Autor....:              CAOA - Fagner Barreto
Data.....:              03/01/2022
Descricao / Objetivo:   Filtra registros marcados e aciona a geração do documento de carga
===========================================================================================
*/
//Static Function zProcMark()
User Function zProcMark()
	Local cAliasQry	:= GetNextAlias()

    Private __cErrDoc := ""

    If !( oMarkBrw:IsMark(__cMark) )
        Help( ,, "CaoaTec",, 'É necessario selecionar um ou mais registros para seguir com o processamento!' , 1, 0)
        Return
    EndIf

    BeginSql Alias cAliasQry
        SELECT ZA3_CDTPDC, ZA3_EMISDC, ZA3_SERDC, ZA3_NRDC, R_E_C_N_O_ AS RECZA3
        FROM %Table:ZA3% ZA3
        WHERE ZA3.ZA3_OK = %Exp:__cMark%
        AND ZA3.ZA3_EDISIT <> '4'
        AND ZA3.%NotDel%
    EndSql

    (cAliasQry)->( DbGoTop() )
    If (cAliasQry)->( !Eof() )

        While (cAliasQry)->( !Eof() )

            __cErrDoc := ""

            If !( zCargaDoc((cAliasQry)->ZA3_CDTPDC, (cAliasQry)->ZA3_EMISDC, (cAliasQry)->ZA3_SERDC, (cAliasQry)->ZA3_NRDC) )

                DbGoTo( (cAliasQry)->RECZA3 )
                RecLock("ZA3", .F.)
                ZA3->ZA3_EDISIT := '3'
                ZA3->ZA3_EDIMSG := __cErrDoc
                ZA3->ZA3_OK     := ""
                ZA3->( MsUnlock() )
            
            Else

                DbGoTo( (cAliasQry)->RECZA3 )
                RecLock("ZA3", .F.)
                ZA3->ZA3_EDISIT := '4'
                ZA3->ZA3_EDIMSG := __cErrDoc
                ZA3->ZA3_OK     := ""
                ZA3->( MsUnlock() )

            EndIf

            (cAliasQry)->( DbSkip() )

        EndDo

    Else
        Help( ,, "CaoaTec",, 'Os registros selecionados ja estão processados!' , 1, 0)
    EndIf

    (cAliasQry)->( DbCloseArea() )

Return

/*
===========================================================================================
Programa.:              zExclMark
Autor....:              CAOA - Fagner Barreto
Data.....:              
Descricao / Objetivo:   Exclui registros marcados  
===========================================================================================
*/
//Static Function zExclMark()
User Function zExclMark()
	Local cAliasQry	:= GetNextAlias()

    If !( oMarkBrw:IsMark(__cMark) )
        Help( ,, "CaoaTec",, 'É necessario selecionar um ou mais registros para seguir com a exclusão!' , 1, 0)
        Return
    EndIf

    //--Ativação das workareas
    ZA3->( DbSetOrder(1) )
    ZA7->( DbSetOrder(1) )
    ZA8->( DbSetOrder(1) )
    ZA9->( DbSetOrder(1) )

    BeginSql Alias cAliasQry
        SELECT R_E_C_N_O_ AS RECZA3
        FROM %Table:ZA3% ZA3
        WHERE ZA3.ZA3_OK = %Exp:__cMark%
        AND ZA3.ZA3_EDISIT <> '4'
        AND ZA3.%NotDel%
    EndSql

    (cAliasQry)->( DbGoTop() )
    If (cAliasQry)->( !Eof() )

        While (cAliasQry)->( !Eof() )

            ZA3->( DbGoTo( (cAliasQry)->RECZA3 ) )

            If ZA7->( DbSeek( FWxFilial("ZA7") + ZA3->( ZA3_CDTPDC + ZA3_EMISDC + ZA3_SERDC + ZA3_NRDC ) ) )

                While ZA7->( !Eof() ) .And.;
                    ZA7->(ZA7_CDTPDC + ZA7_EMISDC + ZA7_SERDC + ZA7_NRDC) == ZA3->( ZA3_CDTPDC + ZA3_EMISDC + ZA3_SERDC + ZA3_NRDC )

                        RecLock("ZA7", .F.)
                        ZA7->( DbDelete() )
                        ZA7->( MsUnlock() )

                    ZA7->( DbSkip() )
                EndDo

            EndIf

            If ZA8->( DbSeek( FWxFilial("ZA8") + ZA3->ZA3_NRDC ) )

                While ZA8->( !Eof() ) .And.;
                    ZA8->(ZA8_CDTPDC + ZA8_EMISDC + ZA8_SERDC + ZA8_NRDC) == ZA3->( ZA3_CDTPDC + ZA3_EMISDC + ZA3_SERDC + ZA3_NRDC )

                        RecLock("ZA8", .F.)
                        ZA8->( DbDelete() )
                        ZA8->( MsUnlock() )   

                    ZA8->( DbSkip() )
                EndDo
            
            EndIf

            If ZA9->( DbSeek( FWxFilial("ZA9") + ZA3->( ZA3_CDTPDC + ZA3_EMISDC + ZA3_SERDC + ZA3_NRDC ) ) )

                RecLock("ZA9", .F.)
                ZA9->( DbDelete() )
                ZA9->( MsUnlock() ) 

            EndIf


            RecLock("ZA3", .F.)
            ZA3->( DbDelete() )
            ZA3->( MsUnlock() )
            
            (cAliasQry)->( DbSkip() )

        EndDo

    Else
        Help( ,, "CaoaTec",, 'Os registros selecionados não podem ser excluidos pois ja estão processados!' , 1, 0)
    EndIf

    (cAliasQry)->( DbCloseArea() )

Return

/*
===========================================================================================
Programa.:              zCargaDoc
Autor....:              CAOA - Fagner Barreto
Data.....:              03/01/2022
Descricao / Objetivo:   Efetua a carga dos registros para geração do documento de carga  
===========================================================================================
*/
Static Function zCargaDoc(cCdtpdc, cEmisdc, cSerdc, cNrdc)
    Local lRet      := .T.
    Local aDadosGW8 := {}
    Local aDadosGWB := {}
    Local aExAutGW1 := {}
    Local aExAutGW8 := {}
    Local aExAutGWB := {}
    Local aExAutGWU := {}

    //--Ativação das workareas
    ZA3->( DbSetOrder(1) )
    ZA7->( DbSetOrder(1) )
    ZA8->( DbSetOrder(1) )
    ZA9->( DbSetOrder(1) )

    If ZA3->( DbSeek( FWxFilial("ZA3") + cCdtpdc + cEmisdc + cSerdc + cNrdc ) )

        //ZA3_FILIAL
        aAdd( aExAutGW1, { 'GW1_FILIAL',  FWxFilial("ZA3")} )
        aAdd( aExAutGW1, { 'GW1_CDTPDC',  ZA3->ZA3_CDTPDC } )                                                                                            
        aAdd( aExAutGW1, { 'GW1_EMISDC',  ZA3->ZA3_EMISDC } )                                                
        aAdd( aExAutGW1, { 'GW1_DTEMIS',  ZA3->ZA3_DTEMIS } )
        aAdd( aExAutGW1, { 'GW1_NRDC'  ,  ZA3->ZA3_NRDC   } )
        aAdd( aExAutGW1, { 'GW1_SERDC' ,  ZA3->ZA3_SERDC  } )
        aAdd( aExAutGW1, { 'GW1_SIT'   ,  ZA3->ZA3_SIT    } )
        aAdd( aExAutGW1, { 'GW1_CDREM' ,  ZA3->ZA3_CDREM  } )                 
        aAdd( aExAutGW1, { 'GW1_CDDEST',  ZA3->ZA3_CDDEST } )
        aAdd( aExAutGW1, { 'GW1_TPFRET',  ZA3->ZA3_TPFRET } )                 
        aAdd( aExAutGW1, { 'GW1_DTIMPL',  ZA3->ZA3_DTIMPL } )
        aAdd( aExAutGW1, { 'GW1_HRIMPL',  ZA3->ZA3_HRIMPL } )
        aAdd( aExAutGW1, { 'GW1_QTVOL' ,  ZA3->ZA3_QTVOL  } )
        aAdd( aExAutGW1, { 'GW1_DSESP' ,  ZA3->ZA3_DSESP  } )      
        aAdd( aExAutGW1, { 'GW1_DANFE' ,  ZA3->ZA3_DANFE  } ) 
        aAdd( aExAutGW1, { 'GW1_AUTSEF',  '1' } ) //--Solicitado por Juarez em 03/02/2022 via whatsapp  

    EndIf

    If ZA7->( DbSeek( FWxFilial("ZA7") + cCdtpdc + cEmisdc + cSerdc + cNrdc ) )

        While ZA7->( !Eof() ) .And.;
            ZA7->(ZA7_CDTPDC + ZA7_EMISDC + ZA7_SERDC + ZA7_NRDC) == cCdtpdc + cEmisdc + cSerdc + cNrdc

            //ZA7_FILIAL
            aAdd( aExAutGW8, { 'GW8_FILIAL',  FWxFilial("ZA7")  } )                                                      
            aAdd( aExAutGW8, { 'GW8_CDTPDC',  ZA7->ZA7_CDTPDC } )                                                                                            
            aAdd( aExAutGW8, { 'GW8_EMISDC',  ZA7->ZA7_EMISDC } )                                                
            aAdd( aExAutGW8, { 'GW8_SERDC' ,  ZA7->ZA7_SERDC  } )
            aAdd( aExAutGW8, { 'GW8_NRDC'  ,  ZA7->ZA7_NRDC   } )
            aAdd( aExAutGW8, { 'GW8_SEQ'   ,  ZA7->ZA7_SEQ    } )                 
            aAdd( aExAutGW8, { 'GW8_ITEM'  ,  ZA7->ZA7_ITEM   } )                 
            aAdd( aExAutGW8, { 'GW8_DSITEM',  ZA7->ZA7_DSITEM } )                 
            //aAdd( aExAutGW8, { 'GW8_CDCLFR', 'RODO'          } )   //Verificar
            aAdd( aExAutGW8, { 'GW8_QTDE'  ,  ZA7->ZA7_QTDE   } )   
            aAdd( aExAutGW8, { 'GW8_VALOR' ,  ZA7->ZA7_VALOR  } )   
            //aAdd( aExAutGW8, { 'GW8_RATEIO', '1'             } )                 
            //aAdd( aExAutGW8, { 'GW8_TRIBP' , '1'             } )  

            aAdd( aDadosGW8, aExAutGW8 )

            aExAutGW8 := {}

            ZA7->( DbSkip() )
        EndDo

    EndIf

    If ZA8->( DbSeek( FWxFilial("ZA8") + cNrdc ) )

        While ZA8->( !Eof() ) .And.;
            ZA8->(ZA8_CDTPDC + ZA8_EMISDC + ZA8_SERDC + ZA8_NRDC) == cCdtpdc + cEmisdc + cSerdc + cNrdc

            //ZA8_FILIAL
            aAdd( aExAutGWB, { 'GWB_FILIAL',  xFilial("ZA8")  } )
            aAdd( aExAutGWB, { 'GWB_CDTPDC',  ZA8->ZA8_CDTPDC } )                                                                                            
            aAdd( aExAutGWB, { 'GWB_EMISDC',  ZA8->ZA8_EMISDC } )    
            aAdd( aExAutGWB, { 'GWB_SERDC' ,  ZA8->ZA8_SERDC  } )
            aAdd( aExAutGWB, { 'GWB_NRDC'  ,  ZA8->ZA8_NRDC   } )
            aAdd( aExAutGWB, { 'GWB_CDUNIT',  ZA8->ZA8_CDUNIT } ) 
            aAdd( aExAutGWB, { 'GWB_QTDE'  ,  ZA8->ZA8_QTDE } )  

            aAdd( aDadosGWB, aExAutGWB )

            aExAutGWB := {}

            ZA8->( DbSkip() )
        EndDo
    
    EndIf

    If ZA9->( DbSeek( FWxFilial("ZA9") + cCdtpdc + cEmisdc + cSerdc + cNrdc ) )
        //ZA9_FILIAL
        aAdd( aExAutGWU, { 'GWU_FILIAL',  xFilial("ZA9")  } )
        aAdd( aExAutGWU, { 'GWU_CDTPDC',  ZA9->ZA9_CDTPDC } )                                                                                            
        aAdd( aExAutGWU, { 'GWU_EMISDC',  ZA9->ZA9_EMISDC } )    
        aAdd( aExAutGWU, { 'GWU_SEQ'   ,  ZA9->ZA9_SEQ    } )    
        aAdd( aExAutGWU, { 'GWU_SERDC' ,  ZA9->ZA9_SERDC  } )
        aAdd( aExAutGWU, { 'GWU_NRDC'  ,  ZA9->ZA9_NRDC   } )
        aAdd( aExAutGWU, { 'GWU_CDTRP' ,  ZA9->ZA9_CDTRP  } )                 
        aAdd( aExAutGWU, { 'GWU_NRCIDD',  ZA9->ZA9_NRCIDD } )
        //aAdd( aExAutGWU, { 'GWU_PAGAR' ,  ZA9->ZA9_PAGAR  } )                                     
        aAdd( aExAutGWU, { 'GWU_CDCLFR',  ZA9->ZA9_CDCLFR } )                                     
        aAdd( aExAutGWU, { 'GWU_CDTPOP',  ZA9->ZA9_CDTPOP } )                                     
    EndIf

    If !zGerDocCar( aExAutGW1, aDadosGW8, aDadosGWB, aExAutGWU)
        lRet := .F.
    EndIf

Return lRet

/*
===========================================================================================
Programa.:              zGerDocCar
Autor....:              CAOA - Fagner Barreto
Data.....:              03/01/2022
Descricao / Objetivo:   Efetua a geração do documento de carga    
===========================================================================================
*/
Static Function zGerDocCar( aExAutGW1, aDadosGW8, aDadosGWB, aExAutGWU )
    Local oModel
    Local oModelGW8
	Local oModelGWB
    Local nI := 0
    Local nY := 0
    Local lRet := .T.
    Local aErro := {}
                            
    oModel := FWLoadModel( 'GFEA044' )
    oModel:SetOperation( 3 )
    oModel:Activate()

    // Capturando submodelos que possuem grid para preenchimento dos itens
    oModelGW8 := oModel:GetModel("GFEA044_GW8")
    oModelGWB := oModel:GetModel("GFEA044_GWB")
                                  
    For nI := 1 To Len( aExAutGW1 )       
        If !( oModel:SetValue('GFEA044_GW1', aExAutGW1[nI][1], aExAutGW1[nI][2] ) ) 
            lRet := .F.
            Exit
        EndIf
    Next
    
    If lRet                                   
        For nI := 1 To Len( aExAutGWU )       
            If !( oModel:SetValue('GFEA044_GWU', aExAutGWU[nI][1], aExAutGWU[nI][2] ) ) 
                lRet := .F.
                Exit
            EndIf
        Next
    EndIf  

    If lRet                                   
        For nI := 1 To Len( aDadosGW8 )

            If nI != 1
                oModelGW8:AddLine() //--Quando possui grid no modelo é necessario adicionar linha a linha
            EndIf

            For nY := 1 To Len( aDadosGW8[nI] )
                If !( oModelGW8:SetValue(aDadosGW8[nI][nY][1], aDadosGW8[nI][nY][2] ) ) 
                    lRet := .F.
                    Exit
                EndIf
            Next
        Next
    EndIf  

    If lRet                                   
        For nI := 1 To Len( aDadosGWB )  

            If nI != 1
                oModelGWB:AddLine() //--Quando possui grid no modelo é necessario adicionar linha a linha
            EndIf

            For nY := 1 To Len( aDadosGWB[nI] )     
                If !( oModelGWB:SetValue(aDadosGWB[nI][nY][1], aDadosGWB[nI][nY][2] ) ) 
                    lRet := .F.
                    Exit
                EndIf
            Next
        Next
    EndIf  

    If lRet
        If ( lRet := oModel:VldData() )
            oModel:CommitData()
        EndIf
    EndIf

    If !lRet
    
        aErro := oModel:GetErrorMessage()
        
    Endif
    
    If Len(aErro) > 0
        //AutoGrLog( "Erro no Item: " + aErro[6] )      
        cDescMsgError := "Erro no Item: " + aErro[4] +' - ' + aErro[6] + CRLF 
        if valtype(aErro[9]) <> 'U'
        cDescMsgError += aErro[9] + CRLF 
        endif   
        cDescMsgError += aErro[7]
        //AutoGrLog(cDescMsgError)
        Conout(cDescMsgError)
        __cErrDoc := cDescMsgError       
    EndIf

    oModel:DeActivate()
 
Return lRet

/*
===========================================================================================
Programa.:              zRemBarra
Autor....:              CAOA - Fagner Barreto
Data.....:              
Descricao / Objetivo:   Inclui a barra ('/' ou '\') no fim do diretorio, caso haja necessidade.   
===========================================================================================
*/
Static Function zRemBarra(cDir)

	Local cBarra := If(isSrvUnix(),"/","\")

	If SubStr(cDir, Len(cDir), 1) != '/' .And. SubStr(cDir, Len(cDir), 1) != '\'
		cDir += cBarra
	EndIf
return cDir

/*
===========================================================================================
Programa.:              zIncluiSA2
Autor....:              CAOA - Fagner Barreto
Data.....:              
Descricao / Objetivo:   Realiza inclusão de cadastro de fornecedor  
===========================================================================================
*/
Static Function zIncluiSA2(oXML)
    Local oModel        := Nil
    Local lRet          := .T.
    Local aErro         := {}
    Local nI            := 0
    Local aIncForn      := {}
    Local cCodForn      := ""
    Local cLoja         := ""
    Local cDescMsgError := ""

    SA2->( DbSetOrder(3) )
    If !( SA2->( DbSeek( FWxFilial('SA2') + oXML:_nfeProc:_NFe:_infNFe:_emit:_CNPJ:TEXT ) ) )

        cCodForn    := GetSxeNum("SA2","A2_COD")
        cLoja	    := PadR("1",TamSx3("A2_LOJA")[1],"0")

        aAdd( aIncForn, { 'A2_FILIAL' ,  FWxFilial('SA2')  } )   
        aAdd( aIncForn, { 'A2_COD'    ,  cCodForn } )
        aAdd( aIncForn, { 'A2_LOJA'   ,  cLoja } )
        aAdd( aIncForn, { 'A2_NOME'   ,  oXML:_nfeProc:_NFe:_infNFe:_emit:_xNome:TEXT } )
        aAdd( aIncForn, { 'A2_NREDUZ' ,  oXML:_nfeProc:_NFe:_infNFe:_emit:_xFant:TEXT } ) 
        aAdd( aIncForn, { 'A2_END'    ,  oXML:_nfeProc:_NFe:_infNFe:_emit:_enderEmit:_xLgr:TEXT } )
        aAdd( aIncForn, { 'A2_NR_END' ,  oXML:_nfeProc:_NFe:_infNFe:_emit:_enderEmit:_nro:TEXT } )
        aAdd( aIncForn, { 'A2_BAIRRO' ,  oXML:_nfeProc:_NFe:_infNFe:_emit:_enderEmit:_xBairro:TEXT } )
        aAdd( aIncForn, { 'A2_EST'    ,  oXML:_nfeProc:_NFe:_infNFe:_emit:_enderEmit:_UF:TEXT } )
        aAdd( aIncForn, { 'A2_COD_MUN',  oXML:_nfeProc:_NFe:_infNFe:_emit:_enderEmit:_cMun:TEXT } )
        aAdd( aIncForn, { 'A2_MUN'    ,  oXML:_nfeProc:_NFe:_infNFe:_emit:_enderEmit:_xMun:TEXT } )
        aAdd( aIncForn, { 'A2_TIPO'   ,  'J' } )
        aAdd( aIncForn, { 'A2_CGC'    ,  oXML:_nfeProc:_NFe:_infNFe:_emit:_CNPJ:TEXT  } )

        oModel := FWLoadModel('MATA020')

        oModel:SetOperation(3)
        oModel:Activate()
                                    
        For nI := 1 To Len( aIncForn )       
            If !( oModel:SetValue('SA2MASTER', aIncForn[nI][1], aIncForn[nI][2] ) ) 
                lRet := .F.
                Exit
            EndIf
        Next

        If lRet
            If ( lRet := oModel:VldData() )
                oModel:CommitData()
            EndIf
        EndIf

        If !lRet
        
            aErro := oModel:GetErrorMessage()

            SA2->( RollBackSX8() )
        Else
            SA2->( ConfirmSx8() )            
        Endif
        
        If Len(aErro) > 0
            //AutoGrLog( "Erro no Item: " + aErro[6] )      
            cDescMsgError := "Erro no Item: " + aErro[4] +' - ' + aErro[6] + CRLF 
            if valtype(aErro[9]) <> 'U'
                cDescMsgError += aErro[9] + CRLF 
            endif   
            cDescMsgError += aErro[7]
            //AutoGrLog(cDescMsgError)
            Conout(cDescMsgError)
            cMsgErro := cDescMsgError       
        EndIf

        oModel:DeActivate()

        oModel:Destroy()

    EndIf

Return lRet

/*
===========================================================================================
Programa.:              zIncluiSA1
Autor....:              CAOA - Fagner Barreto
Data.....:              
Descricao / Objetivo:   Realiza inclusão de cadastro de cliente  
===========================================================================================
*/
Static Function zIncluiSA1(oXML)
    Local oModel        := Nil
    Local lRet          := .T.
    Local aErro         := {}
    Local nI            := 0
    Local cCodCli       := ""
    Local cLoja         := ""
    Local aIncCli       := {}
    Local cDescMsgError := ""

    SA1->( DbSetOrder(3) )
    If !( SA1->( DbSeek( FWxFilial('SA1') + oXML:_nfeProc:_NFe:_infNFe:_dest:_CNPJ:TEXT ) ) )

        cCodCli    := GetSxeNum("SA1","A1_COD")
        cLoja	    := PadR("1",TamSx3("A1_LOJA")[1],"0")

        aAdd( aIncCli, { 'A1_FILIAL' ,  FWxFilial('SA1')  } )   
        aAdd( aIncCli, { 'A1_COD'    ,  cCodCli } )
        aAdd( aIncCli, { 'A1_LOJA'   ,  cLoja } )
        aAdd( aIncCli, { 'A1_NOME'   ,  oXML:_nfeProc:_NFe:_infNFe:_emit:_xNome:TEXT } )
        //aAdd( aIncCli, { 'A1_NREDUZ' ,  oXML:_nfeProc:_NFe:_infNFe:_emit:_xFant:TEXT } ) 
        aAdd( aIncCli, { 'A1_TIPO'   ,  'J' } )
        aAdd( aIncCli, { 'A1_END'    ,  oXML:_nfeProc:_NFe:_infNFe:_emit:_enderDest:_xLgr:TEXT + ", " +;
                                            oXML:_nfeProc:_NFe:_infNFe:_emit:_enderEmit:_nro:TEXT  } )
        //aAdd( aIncCli, { 'A1_NR_END' ,  oXML:_nfeProc:_NFe:_infNFe:_emit:_enderEmit:_nro:TEXT } )
        aAdd( aIncCli, { 'A1_BAIRRO' ,  oXML:_nfeProc:_NFe:_infNFe:_emit:_enderEmit:_xBairro:TEXT } )
        aAdd( aIncCli, { 'A1_EST'    ,  oXML:_nfeProc:_NFe:_infNFe:_emit:_enderEmit:_UF:TEXT } )
        aAdd( aIncCli, { 'A1_COD_MUN',  oXML:_nfeProc:_NFe:_infNFe:_emit:_enderEmit:_cMun:TEXT } )
        aAdd( aIncCli, { 'A1_MUN'    ,  oXML:_nfeProc:_NFe:_infNFe:_emit:_enderEmit:_xMun:TEXT } )
        aAdd( aIncCli, { 'A1_CGC'    ,  oXML:_nfeProc:_NFe:_infNFe:_dest:_CNPJ:TEXT  } )

        oModel := FWLoadModel('MATA020')
        oModel:SetOperation(3)
        oModel:Activate()
                                    
        For nI := 1 To Len( aIncCli )       
            If !( oModel:SetValue('MATA030_SA1', aIncForn[nI][1], aIncForn[nI][2] ) ) 
                lRet := .F.
                Exit
            EndIf
        Next
    
        If lRet
            If ( lRet := oModel:VldData() )
                oModel:CommitData()
            EndIf
        EndIf

        If !lRet
        
            aErro := oModel:GetErrorMessage()
                            
            SA1->( RollBackSX8() )

        Else

            SA1->( ConfirmSx8() )
            
        Endif
        
        If Len(aErro) > 0
            //AutoGrLog( "Erro no Item: " + aErro[6] )      
            cDescMsgError := "Erro no Item: " + aErro[4] +' - ' + aErro[6] + CRLF 
            if valtype(aErro[9]) <> 'U'
                cDescMsgError += aErro[9] + CRLF 
            endif   
            cDescMsgError += aErro[7]
            //AutoGrLog(cDescMsgError)
            Conout(cDescMsgError)
            cMsgErro := cDescMsgError       
        EndIf

        oModel:DeActivate()

        oModel:Destroy()
    
    EndIf

Return lRet

/*
===========================================================================================
Programa.:              
Autor....:              CAOA - Fagner Barreto
Data.....:              
Descricao / Objetivo:     
===========================================================================================
*/
Static Function zVldModel(oModel)
	Local lRet       := .T.
    Local oModelZA3  := oModel:GetModel("ZGFEF002_ZA3")

	If oModel:GetOperation() == MODEL_OPERATION_DELETE
        
        If oModelZA3:GetValue("ZA3_EDISIT") == '4'
            Help( ,, "CaoaTec",, 'Este registro não pode ser excluido pois ja esta processado!' , 1, 0)
            lRet := .F.
        EndIf

    ElseIf oModel:GetOperation() == MODEL_OPERATION_UPDATE

        If oModelZA3:GetValue("ZA3_EDISIT") == '4'
            Help( ,, "CaoaTec",, 'Este registro não pode ser alterado pois ja esta processado!' , 1, 0)
            lRet := .F.
        EndIf

	EndIf

Return lRet

/*
===========================================================================================
Programa.:              zMarkAll
Autor....:              CAOA - Fagner Barreto
Data.....:              
Descricao / Objetivo:     
===========================================================================================
*/
Static Function zMarkAll( oMark, cMarkOk, cTrbAux )

	dbSelectArea( cTrbAux )
	dbGotop()
	While !Eof()
		RecLock( cTrbAux, .F. )

		If Empty( (cTrbAux)->ZA3_OK )
			(cTrbAux)->ZA3_OK := cMarkOk
		Else
			(cTrbAux)->ZA3_OK := "  "
		EndIf

		MsUnLock()

		(cTrbAux)->( dbSkip() )
	EndDo

	dbSelectArea( cTrbAux )
	dbGotop()

	oMark:Refresh()

Return 

//--------------------------------------------------------------

/* Validação do emitente para Destinatário e remetente */
User Function GFEAZA3Emi(cCampo)

	Local lReturn := .T.
	Local cTpDcSent := Posicione("GV5", 1, xFilial("GV5") + M->ZA3_CDTPDC, "GV5_SENTID")
	Local lFilialRem
	Local lFilialDes

	Default cCampo := ReadVar()

	// Documento SAÍDA - Remetente
	If "ZA3_CDREM" $ cCampo
		lFilialRem := Posicione("GU3", 1, xFilial("GU3") + M->ZA3_CDREM, "GU3_EMFIL") // Atribuir o valor de cCampo

		// Se o sentido do  tipo de documento for SAÍDA (2), o remetente deve ser do tipo filial
		If cTpDcSent == "2".AND.lFilialRem == "2"
			Help( ,, 'HELP',, 'Se o sentido do documento é saída, o remetente deve ser filial', 1, 0)
			lReturn := .F.
		Endif
	Endif

	// Documento ENTRADA - Destinatário
	If lReturn.AND."ZA3_CDDEST" $ cCampo
		lFilialDes := Posicione("GU3", 1, xFilial("GU3") + M->ZA3_CDDEST, "GU3_EMFIL") // Atribuir o valor de cCampo

		// Se o sentido do  tipo de documento for ENTRADA (1), o destinatário deve ser do tipo filial
		If cTpDcSent == "1".AND.lFilialDes == "2"
			Help( ,, 'HELP',, 'Se o sentido do documento é entrada, o destinatário deve ser filial', 1, 0) //
			lReturn := .F.
		Endif
	Endif

	// Documento EXTERNO - Remetente
	If lReturn.AND."ZA3_CDREM" $ cCampo
		lFilialRem  := Posicione("GU3", 1, xFilial("GU3") + M->ZA3_CDREM, "GU3_EMFIL") // Atribuir o valor de cCampo

		// Se o sentido do  tipo de documento for EXTERNO (3), o remetente e o destinatário não devem ser do tipo filial
		If cTpDcSent == "3".AND.lFilialRem == "1"
			Help( ,, 'HELP',, 'Se o sentido do documento é externo, o remetente e o destinarário não devem ser filial', 1, 0) //
			lReturn := .F.
		Endif
	Endif

	// Documento EXTERNO - Destinatário
	If lReturn.AND."ZA3_CDDEST" $ cCampo
		lFilialDes 	:= Posicione("GU3", 1, xFilial("GU3") + M->ZA3_CDDEST, "GU3_EMFIL") // Atribuir o valor de cCampo

		// Se o sentido do  tipo de documento for EXTERNO (3), o remetente e o destinatário não devem ser do tipo filial
		If cTpDcSent == "3".AND.lFilialDes == "1"
			Help( ,, 'HELP',, 'Se o sentido do documento é externo, o remetente e o destinarário não devem ser filial', 1, 0) //
			lReturn := .F.
		Endif
	Endif

	// Documento INTERNO - Remetente
	If lReturn.AND."ZA3_CDREM" $ cCampo
		lFilialRem  := Posicione("GU3", 1, xFilial("GU3") + M->ZA3_CDREM, "GU3_EMFIL") // Atribuir o valor de cCampo

		// Se o sentido do  tipo de documento for INTERNO (4), o remetente deve ser do tipo filial
		If cTpDcSent == "4".AND.lFilialRem != "1"
			Help( ,, 'HELP',, 'Se o sentido do documento é externo, o remetente e o destinarário não devem ser filial', 1, 0) //x
			lReturn := .F.
		Endif
	Endif

	// Documento INTERNO - Destinatário
	If lReturn.AND."ZA3_CDDEST" $ cCampo
		lFilialDes 	:= Posicione("GU3", 1, xFilial("GU3") + M->ZA3_CDDEST, "GU3_EMFIL") // Atribuir o valor de cCampo

		// Se o sentido do  tipo de documento for INTERNO (4), o destinatário não devem ser do tipo filial
		If cTpDcSent == "4".AND.lFilialDes != "1"
			Help( ,, 'HELP',, 'Se o sentido do documento é interno, o remetente e o destinarário devem ser filial', 1, 0) //
			lReturn := .F.
		Endif
	Endif

Return lReturn

