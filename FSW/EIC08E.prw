//Bibliotecas
#Include "Totvs.ch"
#Include "FWMVCDef.ch"
#Include "TopConn.ch"
#Include "TbiConn.ch"
#include "fileio.ch"

/*
Autor: Eduatdo Filho (Hub Totvs)
Data: 01/10/2025
Descricao: FUNCAO RESPONSAVEL POR CADASTRO DE SWIFT DA CARTA DE CREDITO (EICLC100)
*/

//Variveis Estaticas
Static cTitulo := "Carta de Credito - Swift"
Static cAliasMVC := "Z16"

User Function EIC08E()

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
		cFiltro := " Z16_FILIAL = '"+SWC->WC_FILIAL+"' AND Z16_LC = '"+SWC->WC_LC_NUM+"' " 
		oBrowse:SetFilterDefault("@" + cFiltro)
	EndIf
	oBrowse:DisableDetails()
	oBrowse:SetOnlyFields({'Z16_FILIAL','Z16_NUMERO','Z16_BANCO','Z16_LC'})

	//Ativa a Browse
	oBrowse:Activate()

	FWRestArea(aArea)

Return Nil

Static Function MenuDef()

	Local aRotina := {}

	//Adicionando opcoes do menu
	ADD OPTION aRotina TITLE "Visualizar"    	ACTION "VIEWDEF.EIC08E" OPERATION 1 ACCESS 0
	ADD OPTION aRotina TITLE "Incluir" 	     	ACTION "VIEWDEF.EIC08E" OPERATION 3 ACCESS 0
	ADD OPTION aRotina TITLE "Alterar" 	     	ACTION "VIEWDEF.EIC08E" OPERATION 4 ACCESS 0
	ADD OPTION aRotina TITLE "Excluir"       	ACTION "VIEWDEF.EIC08E" OPERATION 5 ACCESS 0
	ADD OPTION aRotina TITLE "Copiar"     	 	ACTION "VIEWDEF.EIC08E" OPERATION 9 ACCESS 0
	ADD OPTION aRotina TITLE "Deletar em Massa"	ACTION "U_Z16ALLDEL()"  OPERATION 9 ACCESS 0
	ADD OPTION aRotina TITLE "Layout"  			ACTION "U_Z16FLAYOUT()" OPERATION 9 ACCESS 0
	ADD OPTION aRotina TITLE "Importar"			ACTION "U_Z16FIMP()" 	OPERATION 9 ACCESS 0

Return aRotina

Static Function ModelDef()

	Local oStruct := FWFormStruct(1, cAliasMVC)
	Local oModel
	Local bPre := Nil
	Local bPos := Nil
	Local bCancel := Nil


	//Cria o modelo de dados para cadastro
	oModel := MPFormModel():New("EIC08EM", bPre, bPos, /*bCommit*/, bCancel)
	oModel:AddFields("EIC08EMASTER", /*cOwner*/, oStruct)
	oModel:SetDescription(cTitulo)
	oModel:GetModel("EIC08EMASTER"):SetDescription(cTitulo)
	oModel:SetPrimaryKey({})

Return oModel

Static Function ViewDef()

	Local oModel := FWLoadModel("EIC08E")
	Local oStruct := FWFormStruct(2, cAliasMVC)
	Local oView

	//Cria a visualizacao do cadastro
	oView := FWFormView():New()
	oView:SetModel(oModel)
	oView:AddField("VIEW_EIC08E", oStruct, "EIC08EMASTER")
	oView:CreateHorizontalBox("TELA" , 100 )
	oView:SetOwnerView("VIEW_EIC08E", "TELA")
	
	If Findfunction("EICLC100")
		oView:SetAfterViewActivate({|| 	fDadosSWC()})
	EndIf
	
Return oView

Static Function fDadosSWC()

	Local oModel := FWModelActive()
	Local cFilLC := SWC->WC_FILIAL
	Local cNumLC := SWC->WC_LC_NUM
	Local nOperation := oModel:GetOperation()

	// Somente exibe ParamBox na inclusão (operação 3)
	If nOperation == 3
		oModel:GetModel("EIC08EMASTER"):LoadValue("Z16_FILIAL", cFilLC)
		oModel:GetModel("EIC08EMASTER"):LoadValue("Z16_LC", cNumLC)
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


    //Se não estiver sendo executado via job
    If ! IsBlind()
 
        //Chama a função para buscar arquivos
        cPasta := tFileDialog(;
            cTipArq,;                  // Filtragem de tipos de arquivos que serão selecionados
            cTitulo,;                  // Título da Janela para seleção dos arquivos
            ,;                         // Compatibilidade
            cDirIni,;                  // Diretório inicial da busca de arquivos
            lSalvar,;                  // Se for .T., será uma Save Dialog, senão será Open Dialog
            GETF_RETDIRECTORY;         // Se não passar parâmetro, irá pegar apenas 1 arquivo; Se for informado GETF_MULTISELECT será possível pegar mais de 1 arquivo; Se for informado GETF_RETDIRECTORY será possível selecionar o diretório
        )
 
    EndIf 

Return(cPasta)

/* ------------------------------ FUNCOES DO MENU ------------------------------ */

//Deleta todos os wsift daquela carta de credito
User Function Z16ALLDEL(cFilLC,cNumLC)

	Local cQuery := ""
	Local cAlias := GetNextAlias()

	IF MsgYesNo("Confirma exclusao de todos os registros?", "Caoa - Swift")

		cQuery := " SELECT "
		cQuery += " Z16.R_E_C_N_O_ AS RECNOZ16 "
		cQuery += " FROM " + RetSqlName("Z16") + " Z16 "
		cQuery += " WHERE 1=1 "
		cQuery += " AND Z16.D_E_L_E_T_ = ' ' "
		cQuery += " AND Z16.Z16_FILIAL = '"+Z16->Z16_FILIAL+"' "
		cQuery += " AND Z16.Z16_LC = '"+Z16->Z16_LC+"' "

		TCQUERY cQuery NEW ALIAS (cAlias)

		IF (cAlias)->(!Eof())

			WHILE (cAlias)->(!Eof())

				DBSelectArea("Z16")
				Z16->(DBGoto((cAlias)->RECNOZ16))

				Z16->(RecLock("Z16",.F.))
					Z16->(DbDelete())
				Z16->(MsUnlock())

				Z16->(DbCloseArea())
				(cAlias)->(DbSkip())

			ENDDO

			(cAlias)->(DbCloseArea())
			
			MsgInfo("Swift deletado com Sucesso.","Caoa - Swift")

		ELSE

			MsgInfo("Swift nao encontrado ou lista vazia.","Caoa - Swift")

		ENDIF

	ELSE

		MsgInfo("Cancelado pelo usuario.","Caoa - Swift")

	ENDIF

Return

//Download do arquivo de layout para importacao
User Function Z16FLAYOUT()

	Local cDir
    Local cNomeArq := "layout_caoa_swift.csv"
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
    FWrite(cArquivo, "NUMEROSWIFT;BANCO;DATA"+CRLF)  // Insere CABECARIO do arquivo

	FWrite(cArquivo, "TEXTO_15;TEXTO_3;TEXTO_AAAAMMDD"+CRLF)  // LINHA DE EXEMPLO
	FWrite(cArquivo, "SWIFT01;021;20251231"+CRLF)  // LINHA DE EXEMPLO

    // Fecha arquivo
    fclose(cArquivo)  

	MsgInfo("Layout Exportado com sucesso.","Caoa - Swift")

Return

//Funcao para importacao em massa Z16
User Function Z16FIMP()
	
    Local aArea     := GetArea()
    Private cArqOri := ""
  
    //Mostra o Prompt para selecionar arquivos
    cArqOri := tFileDialog( "CSV files (*.csv) ", 'Seleção de Arquivos', , , .F., )
      
    //Se tiver o arquivo de origem
    If ! Empty(cArqOri)
          
        //Somente se existir o arquivo e for com a extensão CSV
        If File(cArqOri) .And. Upper(SubStr(cArqOri, RAt('.', cArqOri) + 1, 3)) == 'CSV'
            
            Processa({|| fImportaZ16() }, "Importando Swift's...")

			MsgInfo("Swift importado com Sucesso.", "Caoa - Swift")
            
        Else

            MsgStop("Arquivo e/ou extensão inválida!", "Atenção")

        EndIf

    EndIf
      
    RestArea(aArea)

Return

Static Function fImportaZ16()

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
    Local cBanco := ""
    Local cData := ""
      
    //Definindo o arquivo a ser lido
    oArquivo := FWFileReader():New(cArqOri)
      
    //Se o arquivo pode ser aberto
    If (oArquivo:Open())
  
        //Se não for fim do arquivo
        If ! (oArquivo:EoF())
  
            //Definindo o tamanho da régua
            aLinhas := oArquivo:GetAllLines()
            nTotLinhas := Len(aLinhas)
            ProcRegua(nTotLinhas)
              
            //Método GoTop não funciona (dependendo da versão da LIB), deve fechar e abrir novamente o arquivo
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
                        cBanco	:= aLinha[2]
                        cData	:= aLinha[3]

                        Begin Transaction

                            RecLock("Z16", .T.)
                                Z16->Z16_FILIAL	:= cFilLC
                                Z16->Z16_NUMERO	:= cNumero
                                Z16->Z16_BANCO	:= cBanco
                                Z16->Z16_DATA	:= STOD(cData)
								Z16->Z16_LC		:= cNumLC
                            Z16->(MsUnlock())

                        End Transaction

                    EndIf

                EndIf

            EndDo

        Else

            MsgStop("Arquivo não tem conteúdo!", "Atenção")

        EndIf

        //Fecha o arquivo
        oArquivo:Close()
    Else

        MsgStop("Arquivo não pode ser aberto!", "Atenção")
    
    EndIf
  
    RestArea(aArea)

Return
