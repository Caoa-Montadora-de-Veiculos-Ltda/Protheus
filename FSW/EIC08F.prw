//Bibliotecas
#Include "Totvs.ch"
#Include "FWMVCDef.ch"
#Include "TopConn.ch"
#Include "TbiConn.ch"
#include "fileio.ch"

/*
Autor: Eduatdo Filho (Hub Totvs)
Data: 01/10/2025
Descricao: FUNCAO RESPONSAVEL POR CADASTRO DO PROTOCOLO SISCOMEX DA CARTA DE CREDITO (EICLC100)
*/

//Variveis Estaticas
Static cTitulo := "Carta de Credito - Protocolo Siscomex"
Static cAliasMVC := "Z18"

User Function EIC08F()

	Local aArea   := FWGetArea()
	Local oBrowse
	Private aRotina := {}

	//Definicao do menu
	aRotina := MenuDef()

	//Instanciando o browse
	oBrowse := FWMBrowse():New()
	oBrowse:SetAlias(cAliasMVC)
	oBrowse:SetDescription(cTitulo)
	If Findfunction("EICLC100")
		cFiltro := " Z18_FILIAL = '"+SWC->WC_FILIAL+"' AND Z18_LC = '"+SWC->WC_LC_NUM+"' " 
		oBrowse:SetFilterDefault("@" + cFiltro)
	EndIf
	oBrowse:DisableDetails()

	//Ativa a Browse
	oBrowse:Activate()

	FWRestArea(aArea)

Return Nil

Static Function MenuDef()

	Local aRotina := {}

	//Adicionando opcoes do menu
	ADD OPTION aRotina TITLE "Visualizar"    	ACTION "VIEWDEF.EIC08F" OPERATION 1 ACCESS 0
	//ADD OPTION aRotina TITLE "Incluir" 	     	ACTION "VIEWDEF.EIC08F" OPERATION 3 ACCESS 0
	ADD OPTION aRotina TITLE "Alterar" 	     	ACTION "VIEWDEF.EIC08F" OPERATION 4 ACCESS 0
	ADD OPTION aRotina TITLE "Excluir"       	ACTION "VIEWDEF.EIC08F" OPERATION 5 ACCESS 0
	ADD OPTION aRotina TITLE "Copiar"     	 	ACTION "VIEWDEF.EIC08F" OPERATION 9 ACCESS 0
	ADD OPTION aRotina TITLE "Deletar em Massa" ACTION "U_Z18ALLDEL()"  OPERATION 9 ACCESS 0
	ADD OPTION aRotina TITLE "Layout"  			ACTION "U_Z18FLAYOUT()" OPERATION 9 ACCESS 0
	ADD OPTION aRotina TITLE "Importar"			ACTION "U_Z18IMP()" 	OPERATION 9 ACCESS 0
	ADD OPTION aRotina TITLE "Imp Protocolo"    ACTION "U_Z18PROT()" 	OPERATION 3 ACCESS 0

Return aRotina

Static Function ModelDef()

	Local oStruct := FWFormStruct(1, cAliasMVC)
	Local oModel
	Local bPre := Nil
	Local bPos := Nil
	Local bCancel := Nil


	//Cria o modelo de dados para cadastro
	oModel := MPFormModel():New("EIC08FM", bPre, bPos, /*bCommit*/, bCancel)
	oModel:AddFields("EIC08FMASTER", /*cOwner*/, oStruct)
	oModel:SetDescription(cTitulo)
	oModel:GetModel("EIC08FMASTER"):SetDescription(cTitulo)
	oModel:SetPrimaryKey({})

Return oModel

Static Function ViewDef()

	Local oModel := FWLoadModel("EIC08F")
	Local oStruct := FWFormStruct(2, cAliasMVC)
	Local oView

	//Cria a visualizacao do cadastro
	oView := FWFormView():New()
	oView:SetModel(oModel)
	oView:AddField("VIEW_EIC08F", oStruct, "EIC08FMASTER")
	oView:CreateHorizontalBox("TELA" , 100 )
	oView:SetOwnerView("VIEW_EIC08F", "TELA")
	
	If Findfunction("EICLC100")
		oView:SetAfterViewActivate({|| 	fDadosSWC()})
	EndIf
	
Return oView

Static Function fDadosSWC()

	Local oModel := FWModelActive()
	Local cFilLC := SWC->WC_FILIAL
	Local cNumLC := SWC->WC_LC_NUM
	Local nOperation := oModel:GetOperation()

	// Somente exibe ParamBox na inclusao (operacao 3)
	If nOperation == 3
		oModel:GetModel("EIC08FMASTER"):LoadValue("Z18_FILIAL", cFilLC)
		oModel:GetModel("EIC08FMASTER"):LoadValue("Z18_LC", cNumLC)
	EndIf

	oView := FwViewActive()
	oView:Refresh()

Return nil

Static Function fPegaDir()

	Local cPasta := ""  
    Local cDirIni := GetTempPath()
    Local cTipArq := ""
    Local cTitulo := "Selecao de Pasta para Salvar arquivo"
    Local lSalvar := .F.
	
 
	/* ---------------------------- DIRETORIO SALVAR ---------------------------- */


    //Se nao estiver sendo executado via job
    If ! IsBlind()
 
        //Chama a função para buscar arquivos
        cPasta := tFileDialog(;
            cTipArq,;                  // Filtragem de tipos de arquivos que serão selecionados
            cTitulo,;                  // Título da Janela para Selecao dos arquivos
            ,;                         // Compatibilidade
            cDirIni,;                  // Diretório inicial da busca de arquivos
            lSalvar,;                  // Se for .T., será uma Save Dialog, senao será Open Dialog
            GETF_RETDIRECTORY;         // Se nao passar parâmetro, irá pegar apenas 1 arquivo; Se for informado GETF_MULTISELECT será possível pegar mais de 1 arquivo; Se for informado GETF_RETDIRECTORY será possível selecionar o diretório
        )
 
    EndIf 

Return(cPasta)

/* ------------------------------ FUNCOES DO MENU ------------------------------ */

//Deleta todos os wsift daquela carta de credito
User Function Z18ALLDEL(cFilLC,cNumLC)

	Local cQuery := ""
	Local cAlias := GetNextAlias()

	IF MsgYesNo("Confirma exclusao de todos os registros?", "Caoa - Protocolo Siscomex")

		cQuery := " SELECT "
		cQuery += " Z18.R_E_C_N_O_ AS RECNOZ18 "
		cQuery += " FROM " + RetSqlName("Z18") + " Z18 "
		cQuery += " WHERE 1=1 "
		cQuery += " AND Z18.D_E_L_E_T_ = ' ' "
		cQuery += " AND Z18.Z18_FILIAL = '"+Z18->Z18_FILIAL+"' "
		cQuery += " AND Z18.Z18_LC = '"+Z18->Z18_LC+"' "

		TCQUERY cQuery NEW ALIAS (cAlias)

		IF (cAlias)->(!Eof())

			WHILE (cAlias)->(!Eof())

				DBSelectArea("Z18")
				Z18->(DBGoto((cAlias)->RECNOZ18))

				Z18->(RecLock("Z18",.F.))
					Z18->(DbDelete())
				Z18->(MsUnlock())

				Z18->(DbCloseArea())
				(cAlias)->(DbSkip())

			ENDDO

			(cAlias)->(DbCloseArea())
			
			MsgInfo("Swift deletado com Sucesso.","Caoa - Protocolo Siscomex")

		ELSE

			MsgInfo("Swift nao encontrado ou lista vazia.","Caoa - Protocolo Siscomex")

		ENDIF

	ELSE

		MsgInfo("Cancelado pelo usuario.","Caoa - Protocolo Siscomex")

	ENDIF

Return

//Download do arquivo de layout para importacao
User Function Z18FLAYOUT()

	Local cDir
    Local cNomeArq := "layout_caoa_protocolo_siscomex.csv"
    Local cArquivo
    Local nHandle

    cDir := fPegaDir()
    
    // Cria o arquivo
    cArquivo := FCREATE(cDir + '\' + cNomeArq)

    // Abre o arquivo
    nHandle := fopen(cDir + '\' + cNomeArq , FO_READWRITE + FO_SHARED )
    
    // Posiciona no final do Arquivo
    FSeek(cArquivo, 0, FS_END)

    // Comando para escrever no arquivo
    FWrite(cArquivo, "NUMEROPROTOCOLO;DATA"+CRLF)  // Insere CABECARIO do arquivo

	FWrite(cArquivo, "TEXTO_15;TEXTO_AAAAMMDD"+CRLF)  // LINHA DE EXEMPLO
	FWrite(cArquivo, "PROTOCOLO01;20251231"+CRLF)  // LINHA DE EXEMPLO

    // Fecha arquivo
    fclose(cArquivo)  

	MsgInfo("Layout Exportado com sucesso.","Caoa - Protocolo Siscomex")

Return

//Funcao para importacao em massa Z18
User Function Z18IMP()
	
    Local aArea     := GetArea()
    Private cArqOri := ""
  
    //Mostra o Prompt para selecionar arquivos
    cArqOri := tFileDialog( "CSV files (*.csv) ", 'Selecao de Arquivos', , , .F., )
      
    //Se tiver o arquivo de origem
    If ! Empty(cArqOri)
          
        //Somente se existir o arquivo e for com a extensao CSV
        If File(cArqOri) .And. Upper(SubStr(cArqOri, RAt('.', cArqOri) + 1, 3)) == 'CSV'
            
            Processa({|| fImportaZ18() }, "Importando Protocolo Siscomex...")

			MsgInfo("Swift importado com Sucesso.", "Caoa - Protocolo Siscomex")
            
        Else

            MsgStop("Arquivo e/ou extensao invalida!", "Atencao")

        EndIf

    EndIf
      
    RestArea(aArea)

Return

Static Function fImportaZ18()

    Local aArea      := GetArea()
    Local nTotLinhas := 0
    Local cLinAtu    := ""
    Local nLinhaAtu  := 0
    Local aLinha     := {}
    Local oArquivo
    Local aLinhas
	Local cFilLC := SWC->WC_FILIAL
	Local cNumLC := SWC->WC_LC_NUM
    Local cNumero := ""
    Local cData := ""
      
    //Definindo o arquivo a ser lido
    oArquivo := FWFileReader():New(cArqOri)
      
    //Se o arquivo pode ser aberto
    If (oArquivo:Open())
  
        //Se nao for fim do arquivo
        If ! (oArquivo:EoF())
  
            //Definindo o tamanho da régua
            aLinhas := oArquivo:GetAllLines()
            nTotLinhas := Len(aLinhas)
            ProcRegua(nTotLinhas)
              
            //Método GoTop nao funciona (dependendo da versão da LIB), deve fechar e abrir novamente o arquivo
            oArquivo:Close()
            oArquivo := FWFileReader():New(cArqOri)
            oArquivo:Open()
  
            //Enquanto tiver linhas
            While (oArquivo:HasLine())
  
                //Incrementa na tela a mensagem
                nLinhaAtu++
                IncProc("Analisando linha " + cValToChar(nLinhaAtu) + " de " + cValToChar(nTotLinhas) + "...")
                  
                //Pegando a linha atual e transformando em array
                cLinAtu := oArquivo:GetLine()
                aLinha  := StrTokArr(cLinAtu, ";")

                // MAIOR OU IGUAL A 2 PULA O CABECARIO E PEGA O PRIMEIRO REGISTRO
                if nLinhaAtu >= 2

					//somente linha preechida
                    if cLinAtu <> ""

						cNumero	:= aLinha[1]
                        cData	:= aLinha[2]

                        Begin Transaction

                            RecLock("Z18", .T.)
                                Z18->Z18_FILIAL	:= cFilLC
                                Z18->Z18_NUMERO	:= cNumero
                                Z18->Z18_DATA	:= STOD(cData)
								Z18->Z18_LC		:= cNumLC
                            Z18->(MsUnlock())

                        End Transaction

                    EndIf

                EndIf

            EndDo

        Else

            MsgStop("Arquivo nao tem conteudo!", "Atencao")

        EndIf

        //Fecha o arquivo
        oArquivo:Close()
    Else

        MsgStop("Arquivo nao pode ser aberto!", "Atencao")
    
    EndIf
  
    RestArea(aArea)

Return

//Funcao para importacao do Protocolo Siscomex
User Function Z18PROT()
Local aArea     := GetArea()
Local cLC		:= xFilial("SYH")+SWC->WC_LC_NUM
      
If MsgYesNo("Deseja prosseguir com a importa��o do Protocolo?", "ATEN��O!")

	DBSelectArea("SYH")
	DBSetOrder(1)
	DBSeek(cLC)

	While YH_FILIAL+YH_LC_NUM==cLC .AND. !EOF()
		DBSelectArea("SW6")
		DBSetOrder(12)
		IF DBSeek(xFilial("SW6")+SYH->YH_PO_GI)
		   RecLock("Z18",.t.)
		   Z18->Z18_FILIAL := xFilial("Z18")
		   Z18->Z18_LC	   := SWC->WC_LC_NUM
		   Z18->Z18_NUMERO := SW6->W6_XPROSIS
		   Z18->Z18_DATA   := SW6->W6_XDATA
		   Z18->Z18_PO     := SYH->YH_PO_GI
		   Z18->Z18_DI_NUM := SW6->W6_DI_NUM
		   Z18->Z18_REGMAN := SW6->W6_REGMANU
		   MsUnlock()
		EndIf
		DBSelectArea("SYH")
		DbSkip()
	EndDo
	MsgInfo("A importa��o foi conclu�da!")
EndIf

RestArea(aArea)

Return
