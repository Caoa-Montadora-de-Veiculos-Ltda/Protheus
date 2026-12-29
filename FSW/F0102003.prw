#include 'Protheus.ch'
#include 'TopConn.ch'
#Include "FWBrowse.Ch"
#Include "FWFilter.Ch"
#Include "FWMVCDEF.CH"
/*/UltLay
Função que utiliza os layouts cadastrados para exportar os dados do Funções Contas a Pagar.
MIT    : GAP 15 - FILTROS E RELATORIOS CONTAS A PAGAR - MIT041
Author : Rodrigo Salomão  
Since  : 14/04/2025
/*/
User Function UltLay()
	Local aParamBox := {}
	Local aParamRet := {}
	Local lRet      := .T.
	Local nPos      := 0 
	Local cFiltro   := ""

	Private oBrowse := GetObjBrow()
	Private oFilter := oBrowse:FwFilter()

	///Se Tiver Layouts Cadastrados  
	if CarrOpcs() //<== Função que Carrega as Opções do Pergunte

		if MsgNoYes("Para uma melhor performance, antes de utilizar um layout CAOA, aplique o filtro desejado!"+;
					 Chr(13)+Chr(10)																		   +;					
					 Chr(13)+Chr(10)																		   +;
					 "Deseja Continuar?"																	   ,;					
					 "ATENÇÃO"																					;
				   )

			aAdd(aParamBox,{2,"Layout","",aLayout,100,"",.F.}) //Tipo Lista - MV_PAR01    

			While .T.
				lRet := .T.

				if Parambox(aParambox,"Parâmetros",@aParamRet,,,,,,,,,.T.)

					///Valida se usuario selecionou algum layout
					if Empty(AllTrim(MV_PAR01))
						MsgAlert("Não foi selecionado nenhum layout, favor selecione antes de continuar.","Atenção")
						lRet := .F.
					Endif

					///Se der tudo certo 
					if lRet
						nPos    := AScan(aLayout,MV_PAR01) 	//<== Procura O Layout Selecionado pela Descrição					
						cFiltro := FilConver(oFilter) 		//<== Função que Converte o filtro para SQL
					
						Processa({|| GeraExcel(cFiltro,nPos)},'Gerando Excel...', 'Aguarde...') //<== Função que Gera o Excel com o Layout selecionado.
						Exit
					Endif
				Else					
					Exit
				Endif
			EndDo
		Endif
	
	///Se não encontrar Layouts Cadastrados
	Else
		MsgAlert("Este usuario não possui Layouts cadastrados."		    +;
				 Chr(13)+Chr(10)							   		    +;
				 Chr(13)+Chr(10)							   		    +;
				 "Favor Cadastre um Layout antes de Exportar os dados." ,; 
				 "Atenção"												 ;
				)
	Endif

Return
/*/FilConver
Função que Converte o filtro para SQL
@Author : Rodrigo Salomão  
@Since  : 12/06/2025
/*/
Static Function FilConver(oFilter)
	Local nX      := 0
	Local nY      := 0
	Local nZ      := 0
	Local nIndex  := 0
	Local nPos    := 0
	Local aFiltro := oFilter:aFilter	//<== Recebe Filtros
	Local aAtivo  := oFilter:CheckFil() //<== Recebe Qual estão ativo
	Local aSubFil := {}
	Local cFiltro := ""
	Local cCampo  := ""
	Local cOpera  := ""
	Local xValor  := ""

	///Passa pela divisão dos filtros
	For nX := 1 To Len(aFiltro)

		///Verifica se o Filtro estão Ativo
		if aAtivo[nX]

			nPos := 0

			For nY := 1 To Len(Separa(aFiltro[nX][2],".AND.",.T.))
				
				///Recebe detalhes do Filtro
				aSubFil := aFiltro[nX][4]
				cCampo  := " "+aSubFil[nPos+=1][1]+" "
				cOpera  :=     aSubFil[nPos+=1][1]
				xValor  :=     aSubFil[nPos+=1][1]
				nPos    += 1

				///Ajusta o Operador
				if cOpera == "=="
					cOpera := " = "
				Else
					cOpera := " "+cOpera+" "
				Endif
				
				///Verifica se o Filtro foi preenchido por janela
				For nZ := 1 To Len(oFilter:AOBJFILASK)
					nIndex := Val(oFilter:AOBJFILASK[nZ][1]:CPROFIELID)

					///Recebe Valor Digitado na janela
					if nIndex == nX
						xValor := oFilter:AOBJFILASK[nZ][2][nPos-1][1]
						Exit
					Endif
				Next nZ

				///Se Data, Converte para Texto
				if ValType(xValor) == "D"
					xValor := " '"+DTOS(xValor)+"' "
				
				///Se Numerico, Converte para Texto
				Elseif ValType(xValor) == "N"
					xValor := " '"+AllTrim(Str(xValor))+"' "
				
				///Se Texto, Adiciona ' '
				Elseif ValType(xValor) == "C"
					xValor := " '"+AllTrim(xValor)+"' "
				
				Endif

				///Ignora filtros que não digitaram os valores.
				if !("%" $ xValor)
					cFiltro += " AND "+cCampo+cOpera+xValor+" "
				Endif
			Next nY
		Endif
	Next nX

Return cFiltro
/*/CarrOpcs  
Função que utiliza o layout para exportar os dados do Funções Contas a Pagar
MIT    : GAP 15 - FILTROS E RELATORIOS CONTAS A PAGAR - MIT041
Author : Rodrigo Salomão  
Since  : 14/04/2025
/*/
Static Function CarrOpcs()
	Local lRet 		 := .F.
	Local cQryZBA    := "" 

	Public aLayout   := {}
	Public aLayCod   := {}


	//////////////////////////////////
	/// Carrega Opções no Pergunte ///
	//////////////////////////////////

		///Se tabela aberta, fecha
		if Select("QRYZBA") > 0
			QRYZBA->(DbCloseArea())
		Endif

		cQryZBA := " SELECT ZBA_COD, ZBA_DESCR "
		cQryZBA += " FROM "+RetSQLName("ZBA")+" ZBA "
		cQryZBA += " WHERE ZBA_FILIAL = '"+xFilial("ZBA")+"' "
		cQryZBA += " AND ZBA.D_E_L_E_T_ <> '*' "
		cQryZBA += " AND ZBA_USER = '"+(RetCodUsr())+"' "
		cQryZBA += " AND ZBA_STATUS = '1' "
		cQryZBA := ChangeQuery(cQryZBA)

		TcQuery cQryZBA New Alias "QRYZBA"

		While QRYZBA->(!EOF())
			
			aAdd( aLayout , AllTrim(QRYZBA->ZBA_DESCR) ) //<== Adiciona opção no Pergunte
			aAdd( aLayCod , QRYZBA->ZBA_COD   ) //<== Adiciona Codigo de cada Layout

			lRet := .T.

			QRYZBA->(DbSkip())
		EndDo	
		QRYZBA->(DbCloseArea())

Return lRet
/*/GeraExcel
Função que Gera o Excel com os dados do Browse.
MIT    : GAP 15 - FILTROS E RELATORIOS CONTAS A PAGAR - MIT041
Author : Rodrigo Salomão
Since  : 14/04/2025
/*/
Static Function GeraExcel(cFiltro,nPos)
	    Local cCodLay  	:= aLayCod[nPos]                                       //<== Codigo Layout
	    Local cDescLay 	:= aLayout[nPos]                                       //<== Descrição Layout
        Local aDados   	:= CarrDados(cFiltro,cCodLay)                          //<== Carrega Dados do Filtro
        Local oXlsx       	:= FwPrinterXlsx():New()       
        Local cCaminho    	:= GetTempPath()
        Local cFilename   	:= "Rel_"	+ SubStr( cDescLay	,1	,20 ) + "_" + DtoS(date() ) + "_" + StrTran( time()	,":","") 
		Local cNomeAba		:= "Rel_"	+ SubStr( cDescLay	,1	,20 ) + "_" + DtoS(date() )
        Local oCellHorAlign  := FwXlsxCellAlignment():Horizontal()
        Local oCellVertAlign := FwXlsxCellAlignment():Vertical()
        Local cFCalibri      := FwPrinterFont():Calibri()
        Local nI             := 0
        Local nD             := 0
        Local nJ             := 0
        Local nLin           := 1  
        Local aCampos        := CarrCamps(cCodLay,1)                                 //<== Carrega os Campos do Layout (1=Nome Campo;2=Descrição Campo)
        Local aCabec         := CarrCamps(cCodLay,2)                                 //<== Carrega os Campos do Layout (1=Nome Campo;2=Descrição Campo)
		Local aTpPic         := {}


        oXlsx:Activate(cCaminho+cFilename)                                           //<== Cria o Arquivo Excel no Caminho
        oXlsx:AddSheet( cNomeAba ) 													//<== Adiciona a Aba Forecast			

       	oXlsx:SetBorder(.T., .T., .T., .T., FwXlsxBorderStyle():Thin(), "FFFFFF")    //<== Configura Borda
        
        ///Limpa os Espaços de Impressão (Linhas e Colunas)
        For nI := 1 To Len(aDados)+1
            For nD := 1 To Len(aCabec)
                oXlsx:SetValue(nI,nD,"")
            Next nD
        Next nI

        oXlsx:ResetBorder()

        ///Ajusta Largura das Colunas de acordo com o Tamanho do campo
        For nI := 1 To Len(aCampos)
            oXlsx:SetColumnsWidth(nI , nI , ( GetSX3Cache(AllTrim(aCampos[nI]), "X3_TAMANHO" ) * 1.33 )) //<== Muda a Largura da Coluna de acordo com o tamanho do campo
			aAdd(aTpPic,{ AllTrim(aCampos[nI]), GetSX3Cache(AllTrim(aCampos[nI]), "X3_TIPO"), PesqPict( "SE2", aCampos[nI] ),0 })
        Next nI

        For nI := 1 To Len(aDados)
            
            ///Se For a Primeira Linha, Imprime o Cabeçalho
            if nLin == 1
                ///Configura Celulas
                    oXlsx:SetCellsFormat(oCellHorAlign:Center(), oCellVertAlign:Center(),.T., 0, "000000", "CACACA", "") //<== Formato da Celula
                    oXlsx:SetFont(cFCalibri, 11, .F., .T., .F.)                                                          //<== Coloca inofrmações da Fonte
                    oXlsx:SetBorder(.T., .T., .T., .T., FwXlsxBorderStyle():Thin(), "000000")                            //<== Informação das bordas

                ///Imprime o Cabeçalho  
                    For nJ := 1 To Len(aCabec)
                        oXlsx:SetValue(nLin,nJ ,aCabec[nJ])  //<== Adiciona os Titulos das Colunas
                    Next nJ 

                    nLin := nLin + 1 //<== Pula para a Proxima Linha
            Endif

            ///Configura Celulas 
                oXlsx:SetCellsFormat(oCellHorAlign:Center(), oCellVertAlign:Center(), .T., 0, "000000", "FFFFFF", "") //<== Formato da Celula
                oXlsx:SetFont(cFCalibri, 10, .F., .F., .F.)                                                           //<== Coloca inofrmações da Fonte
                oXlsx:SetBorder(.T., .T., .T., .T., FwXlsxBorderStyle():Thin(), "000000")                             //<== Informação das bordas

            ///Imprime os Dados
                For nD := 1 To Len(aDados[nI])
                   	
					///Se Valor, aplica formatação
					if  ("@E" $ aTpPic[nD][3]) .And. (GetSX3Cache(AllTrim(aCampos[nD]), "X3_TIPO") == "N")
						oXlsx:SetCellsFormat(oCellHorAlign:Right()  , oCellVertAlign:Center(), .T., 0, "000000", "FFFFFF", FormatPic(aDados[nI][nD],aTpPic[nD][3])) //<== Formato da Celula
						aTpPic[nD][4] += aDados[nI][nD]
					Else
						oXlsx:SetCellsFormat(oCellHorAlign:Center(), oCellVertAlign:Center(), .T., 0, "000000", "FFFFFF", "") //<== Formato da Celula
					Endif

					oXlsx:SetValue(nLin,nD,aDados[nI][nD])   //<== Adiciona os Dados nas colunas
                Next nD

            nLin := nLin + 1 //<== Pula para a Proxima Linha
        Next nI

		///Imprime os Totais
			oXlsx:SetColumnsWidth(nLin,nLin,30) //<== Deixa a linha mais larga
			oXlsx:ResetBorder() 			    //<== Reseta a Borda das Celulas

			For nD := 1 To Len(aTpPic)
				
				oXlsx:SetCellsFormat(oCellHorAlign:Right()  , oCellVertAlign:Center(), .T., 0, "000000", "CACACA", FormatPic(aTpPic[nD][4],aTpPic[nD][3])) //<== Formato da Celula
				oXlsx:SetFont(cFCalibri, 12, .F., .T., .F.)                                                          									   //<== Coloca inofrmações da Fonte
				
				///Se Valor, aplica formatação
				if  ("@E" $ aTpPic[nD][3]) .And. (GetSX3Cache(AllTrim(aCampos[nD]), "X3_TIPO") == "N")
					oXlsx:SetValue(nLin,nD,aTpPic[nD][4])   //<== Adiciona os Dados nas colunas
				Else
					oXlsx:SetValue(nLin,nD,"")   //<== Adiciona os Dados nas colunas
				Endif				
			Next nD
			

    ////////////////////////////////////////////////////
    /// Limpa as Configurações, Salva e Abre o Excel ///
    ////////////////////////////////////////////////////

        oXlsx:ResetFont()          //<== Reseta fonte
        oXlsx:ResetCellsFormat()   //<== Reseta Fornatamão das celulas
        oXlsx:EraseBaseFile()      //<== Limpa Base do Arquivo
        oXlsx:toXlsx()             //<== Converte para Xlsx
        oXlsx:DeActivate()         //<== Desativo o Objeto
        oXlsx:Destroy()            //<== Destroi o Objeto
        
        /*
        if !File(cCaminho)
            MakeDir(cCaminho,,.F.)
        Endif
        */

        If File(cFilename)
            If !fErase(cFilename) == 0
                MsgAlert('Ocorreram problemas na tentativa de deletar o arquivo '+AllTrim(cFilename)+'.')
            EndIf
        Endif

        WinExec("explorer.exe "+cCaminho+cFilename+".Xlsx") //<== Abre o Arquivo Excel
Return
/*/FormatPic
Função que Formata a Picture dos campos numericos
@Author : Rodrigo Salomão  
@Since  : 13/06/2025
/*/
Static Function FormatPic(nValor,cPicture)

	cPicture := AllTrim(Transform(nValor,cPicture))
	
	///Troca , por .
	cPicture := StrTran(cPicture, ",", "#")
	cPicture := StrTran(cPicture, ".", ",")
	cPicture := StrTran(cPicture, "#", ".")

	///Substitui os numeros por Zero
	cPicture := StrTran(cPicture, "9", "0" )
	cPicture := StrTran(cPicture, "8", "0" )
	cPicture := StrTran(cPicture, "7", "0" )
	cPicture := StrTran(cPicture, "6", "0" )
	cPicture := StrTran(cPicture, "5", "0" )
	cPicture := StrTran(cPicture, "4", "0" )
	cPicture := StrTran(cPicture, "3", "0" )
	cPicture := StrTran(cPicture, "2", "0" )
	cPicture := StrTran(cPicture, "1", "0" )

Return cPicture
/*/CarrDados
Função que Carrega Dados do Filtro
MIT    : GAP 15 - FILTROS E RELATORIOS CONTAS A PAGAR - MIT041
Author : Rodrigo Salomão  
Since  : 14/04/2025
/*/
Static Function CarrDados(cFiltro,cCodLay)
    Local cQrySE2 := ""
    Local cCampos := ""
	Local cTipo   := ""
	Local cData   := ""
	Local cValor  := ""
	Local cPic	  := ""
    Local aCampos := CarrCamps(cCodLay,1) //<== Carrega os Campos do Layout (1=Nome Campo;2=Descrição Campo)
    Local nI      := 0 
	Local nRecBKP := SE2->(Recno()) 
    Local aDados  := {}
    Local aCols   := {}

    ///////////////////////////////////////////////
    /// Formata o Texto com os campos do Layout ///
    ///////////////////////////////////////////////

        For nI := 1 To Len(aCampos)
            
            ///Se Não tiver Campo
            if Empty(AllTrim(cCampos))
                cCampos := aCampos[nI]
            
            ///Se Já tiver Campo
            Else
                cCampos += ", "+aCampos[nI]
            Endif
        Next nI 

    ////////////////////////////////////////////
    /// Realiza a Query para buscar os Dados ///
    ////////////////////////////////////////////

        ///Se Tabela aberta, Fecha tabela
        if Select("QRYSE2") > 0
            QRYSE2->(DbCloseArea())
        Endif

        cQrySE2 := " SELECT R_E_C_N_O_ AS RecSE2, "+cCampos+" "
        cQrySE2 += " FROM "+RetSQLName("SE2")+" SE2 "
        cQrySE2 += " WHERE SE2.D_E_L_E_T_ <> '*' "
		
		///Se usuario visualiza somente uma filial
		if ValType(oBrowse:CBOTFUN) == "C" .Or. ValType(oBrowse:CTOPFUN) == "C"
			cQrySE2 += " AND E2_FILIAL = '"+xFilial("SE2")+"' "
		Endif

        cQrySE2 += " " + cFiltro
        cQrySE2 := ChangeQuery(cQrySE2)

		cQrySE2 := StrTran(cQrySE2, "..", "=") //<== Troca .. por = //Iserido 24/07/2025

        TcQuery cQrySE2 New Alias "QRYSE2"

        While QRYSE2->(!EOF())
            
            aCols  := {} 				  //<== Limpa Vetor 
			SE2->(DbGoTo(QRYSE2->RecSE2)) //<== Posiciona no Registro

            ///Adiciona Dados das colunas no Vetor
            For nI := 1 To Len(aCampos)

				cTipo := GetSX3Cache(AllTrim(aCampos[nI]), "X3_TIPO" ) 		//<== Busca Tipo do Campo
								
				///Se for Tipo Numerido, Formata Texto
				if cTipo == "N"
					cPic   := PesqPict( "SE2", aCampos[nI] )			    //<== Recebe a Picture do campo
					cValor := SE2->&(aCampos[nI])

					aAdd(aCols,cValor)

				///Se for Tipo Data, Formata Texto
				Elseif cTipo == "D"

					cData := DToC(SE2->&(aCampos[nI]))
					aAdd(aCols,cData)
				
				///Se não for Data ou Numerico  
				Else
					aAdd(aCols,SE2->&(aCampos[nI])) 						//<== Adiciona o Dado da Coluna da Vez
				Endif

            Next nI
            
            aAdd(aDados,aCols) //<== Adiciona Linha com os Dados das Colunas

            QRYSE2->(DbSkip())
        EndDo
        QRYSE2->(DbCloseArea())

		SE2->(DbGoTo(nRecBKP)) //<== Volta Recno anterior

Return aDados
/*/CarrCamps
Função que Busca os campos do Layout Cadastrado
MIT    : GAP 15 - FILTROS E RELATORIOS CONTAS A PAGAR - MIT041
Author : Rodrigo Salomão  
Since  : 14/04/2025
/*/
Static Function CarrCamps(cCodLay,nOpc)
	Local aCampos   := {}
	Local cQryZBB   := "" 


		///Se tabela aberta, fecha
		if Select("QRYZBB") > 0
			QRYZBB->(DbCloseArea())
		Endif

		cQryZBB := " SELECT ZBB_COD, ZBB_CAMPO, ZBB_DESCR "
		cQryZBB += " FROM "+RetSQLName("ZBB")+" ZBB "
		cQryZBB += " WHERE ZBB_FILIAL = '"+xFilial("ZBB")+"' "
		cQryZBB += " AND ZBB.D_E_L_E_T_ <> '*' "
		cQryZBB += " AND ZBB_COD = '"+cCodLay+"' "
		cQryZBB += " ORDER BY R_E_C_N_O_ "
		cQryZBB := ChangeQuery(cQryZBB)

		TcQuery cQryZBB New Alias "QRYZBB"

		While QRYZBB->(!EOF())

            ///Se for Nome dos Campos
            if nOpc == 1
			    aAdd( aCampos , AllTrim(QRYZBB->ZBB_CAMPO) ) //<== Adiciona opção no Pergunte

            ///Se for Descrição dos Campos
            Elseif nOpc == 2
                aAdd( aCampos , AllTrim(QRYZBB->ZBB_DESCR) ) //<== Adiciona opção no Pergunte
            Endif

			QRYZBB->(DbSkip())
		EndDo	
		QRYZBB->(DbCloseArea())

Return aCampos
/*/ImpLay
Função que Importa e Cadastra os layouts CSV.
MIT    : GAP 15 - FILTROS E RELATORIOS CONTAS A PAGAR - MIT041
Author : Rodrigo Salomão  
Since  : 14/04/2025
/*/
User Function ImpLay()

	Local aParamBox := {}
	Local aParamRet := {}
	Local lRet      := .T.
	Local aButtons  := {}
    
    aAdd(aParambox,{6,"Local do Arquivo",GetTempPatch() + Space(150),"","","",85,.T.,"Todos os arquivos (*.csv) |*.csv",GetTempPath()})

	While .T.
		if Parambox(aParambox,"Parametros",@aParamRet,,,,,,,,,.T.)

			///Se tiver vazio
			if Empty(AllTrim(MV_PAR01))
				MsgAlert("O caminho do arquivo estão em branco, favor digitar o caminho do arquivo.","Atenção")
			Else

				///Se não encontrar o arquivo
				If !File(MV_PAR01)
					MsgAlert("Arquivo não encontrado no caminho informado, favor verificar o caminho digitado.","Atenção")
				Else
					Processa( { || lRet := VldArq(MV_PAR01) }, 'Validando Arquivo...', 'Aguarde...') //<== Função que Valida o Arquivo Csv
					
					///Se arquivo deu certo
					if lRet 
						aButtons := { { .F., Nil }, { .F., Nil }, { .F., Nil }, { .F., Nil }, { .F., Nil }, { .F., Nil }, { .T., 'Confirmar' }, { .T., 'Fechar' }, { .T., Nil }, { .F., Nil }, { .F., Nil }, { .F., Nil }, { .F., Nil }, { .F., Nil } }
						if (FWExecView( "INCLUIR", 'VIEWDEF.F0102002', 3,, { | u | .T. },,, aButtons ) == 1)
							lRet := .F.
						Endif
						Exit
					Endif
				Endif
			Endif
		Else
			MsgAlert("Parametros não informados.","Atenção")
			Exit
		Endif
	EndDo

Return
/*/{Protheus.doc} VldArq
Função que Valida o arquivo Csv
MIT    : GAP 15 - FILTROS E RELATORIOS CONTAS A PAGAR - MIT041
Author : Rodrigo Salomão  
Since  : 14/04/2025
/*/
Static Function VldArq(cArquivo)
	Local oFile
	Local aCabec := {}
	Local nCampo := 0 
	Local cLog   := ""
	Local lRet   := .T.

	oFile := FWFileReader():New(cArquivo)

	if oFile:Open()
		
		///Se tiver linha, faça
		if (oFile:hasLine())

			///Recebe cabeçalho
			aCabec := Separa(oFile:GetLine(),";",.T.) 

			///Se tiver cabeçalho 
			if Len(aCabec) > 0

				///Valida Campo a Campo
				For nCampo := 1 To Len(aCabec)

					if !(ValType(GetSX3Cache(AllTrim(aCabec[nCampo]), "X3_CAMPO")) == "C")
						
						///Se Log estiver Vazio
						if Empty(AllTrim(cLog))
							cLog += "Alguns campos não foram encontrados, segue lista de campos:"+Chr(13)+Chr(10)
							cLog += " - O Campo "+AllTrim(aCabec[nCampo])+" não existe na empresa logada."+Chr(13)+Chr(10)
						Else
							cLog += " - O Campo "+AllTrim(aCabec[nCampo])+" não existe na empresa logada."+Chr(13)+Chr(10)
						Endif
					Endif

				Next nCampo

				///Se Tiver campo com erro
				if !(Empty(AllTrim(cLog)))
					MsgAlert(cLog,"Atenção")
					lRet := .F.
				Endif
			
			///Se não tiver campos 
			Else
				MsgAlert("O arquivo enviado não possui campos ou o delimitador estão incorreto!"+;
						 Chr(13)+Chr(10)													   +;
						 Chr(13)+Chr(10)													   +;
						 "Favor verificar se o delimitador é igual a ; "                       ,;
						 "Atenção"																;
						)
				lRet := .F.
			Endif
		Endif

	///Se Arquivo não abrir
	Else
		MsgAlert("Erro ao tentar abrir o arquivo.","Atenção")
		lRet := .F.
	Endif

Return lRet
