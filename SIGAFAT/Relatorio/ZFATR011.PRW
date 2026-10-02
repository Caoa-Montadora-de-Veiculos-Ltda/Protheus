#Include "Protheus.Ch"
#Include "Totvs.Ch"
#Include 'parmtype.ch'
#Include "TBICONN.CH"
#Include 'TOPCONN.CH'

#Define CRLF Chr(13) + Chr(10)

/*/{Protheus.doc} ZFATR011
    Relatório consolidado de baixas FIDC
    @type user function
    @author Victor Gisoldi Matos
    @since 25/09/2026
    @version 1.0
    @param param_name, param_type, param_descr
    @return return_var, return_type, return_description
    @example
    (examples)
    @see (links_or_references)
/*/
User Function ZFATR011(_aParam)

Local _lJob 	:= IsBlind()    As Logical
Local _lAbre	:= .F.          As Logical
Local _lRet                     As Logical
Local _nPos                     As Numeric 
Local _cEmpresa                 As Character	
Local _cFilial                  As Character

Begin Sequence

	_cMsg := "[ ZFATR011 ] Iniciando a consolidação dos Pagamentos Efetivados (FIDC - CAOA)"
	U_ZGenConOut( _cMsg, "ZFATR011")

	//sendo job testar parametros
	If _lJob

		If ValType(_aParam) == "A"

			_cEmpresa 	:=  _aParam[1]
			_cFilial 	:=  _aParam[2]
			U_ZGenConOut("INICIANDO EMPRESA " + _cEmpresa)
			U_ZGenConOut("INICIANDO FILIAL "  + _cFilial)
			RpcClearEnv()
			RpcSetType(3)
			Prepare Environment Empresa _cEmpresa Filial _cFilial Modulo "FAT"
			_lAbre		:= .T.

		ElseIf Type("cFilAnt") <> "C"

			_cEmpresa	:=	"01"
			_cFilial	:=  "2010022001"
			U_ZGenConOut("INICIANDO EMPRESA "+_cEmpresa)
			U_ZGenConOut("INICIANDO FILIAL "+_cFilial)
			RpcClearEnv()
			RpcSetType(3)
			Prepare Environment Empresa _cEmpresa Filial _cFilial Modulo "FAT"
			_lAbre		:= .T.

		EndIf

        If !LockByName("ZFATR011",.T.,.T.)  

            //tentar locar por 10 segundos caso não consiga não prosseguir
            _lRet := .F.

            For _nPos := 1 To 10

                Sleep( 1000 ) // Para o processamento por 1 segundo

                If LockByName("ZFATR011",.T.,.T.)

                    _lRet := .T.

                EndIf

            Next	

            If !_lRet

                If !_lJob

                    MsgInfo("Já existe um processamento em execução rotina ZFATR011, aguarde!")

                Endif 

                _cMsg := "["+Left(DtoC(Date()),5)+"]["+Left(Time(),5)+"][ ZFATR011 ] Já existe um processamento em execução, aguarde!"
                U_ZGenConOut( _cMsg, "ZFATR011")
                Break

            EndIf

        EndIf
    
    EndIf

    If !_lJob

		lRet := FWMsgRun(,{| _oSay | ZFATR011A(_lJob) },,"Buscando os Pagamentos Efetivados (FIDC - CAOA), aguarde...")

	Else

		U_ZGenConOut("["+Left(DtoC(Date()),5)+"]["+Left(Time(),5)+"][ ZFATR011 ] Buscando os Pagamentos Efetivados (FIDC - CAOA)")
		lRet := ZFATR011A(_lJob)

	Endif

	UnLockByName("ZFATR011",.T.,.T.)
	_cMsg	:= "["+Left(DtoC(Date()),5)+"]["+Left(Time(),5)+"][ ZFATR011 ] Finalizado a consolidação dos Pagamentos Efetivados (FIDC - CAOA)"
	U_ZGenConOut( _cMsg, "ZFATR011")

End Sequence

//Caso abriu o processo empresa e filial tem que fechar
If  _lAbre	

	Reset Environment
	
Endif

Return 

/*/{Protheus.doc} ZFATR011A
    Executa o relatório via Job, ou via Rotina do menu. Este será enviado por e-mail para as pessoas contidas no parâmetro.
    @type  Static Function
    @author Victor Gisoldi Matos
    @since 29/09/2026
    @version version
    @param param_name, param_type, param_descr
    @return return_var, return_type, return_description
    @example
    (examples)
    @see (links_or_references)
/*/
Static Function ZFATR011A(lJob)

Local aFidc     := {}                                                           As Array
Local aLinha    := {}                                                           As Array
Local aRet      := {}                                                           As Array
Local aParam    := {}                                                           As Array
Local cErro     := ""                                                           As Character
Local lReturn   := .T.                                                          As Logical
Local lEmail    := .F.                                                          As Logical
Local cDataIni  := ""                                                           As Character
Local cDataFim  := ""                                                           As Character
Local cStatus   := ""                                                           As Character
Local cAlias 	:= GetNextAlias()                                               As Character
Local cTitle    := "Pagamentos Efetivados - FIDC"                               As Character
Local aCombo    := {"1 - Envio Aprovado",;
                    "2 - Envio Reprovado",;
                    "3 - Aguardando Retorno",;
                    "4 - Pagamento Recusado",;
                    "5 - Pagamento Aprovado" }                                  As Array //1=Aprovado;2=Reprovado;3=Aguardando Retorno;5=Pagamento Aprovado;4=Pagamento Recusado
Local oExcel     := Nil
Local oFWMsExcel := Nil
Local cArquivo	 := ""                                                          As Character
Local cDiretorio := ""                                                          As Character

Begin Sequence

    //Tela de parâmetros para o relatório
    If !lJob 

        // Monta array de parametros para tela
	    aParam	 := {}

        //				{ Tipo , Descricao              , Inicializador     , Picture   , Mascara   , consulta F3   , Validacao , Tamanho   , Obrigatorio }
        aAdd( aParam ,	{ 1	   , OemToAnsi("Data De")   , Ctod(Space(8))    ,           ,           , 	            , 	        , 050	    , .T.	     } ) // [01]
        aAdd( aParam ,	{ 1	   , OemToAnsi("Data Ate")  , Ctod(Space(8))    ,           ,           , 	            , 	        , 050	    , .T.	     } ) // [02]
        aAdd( aParam ,	{ 2	   , OemToAnsi("Status")    , ""		        , aCombo    , 090	    , ".T."	        , .T.					             } ) // [09]

        ParamBox( aParam , cTitle , aRet , , , .T. , , , , "ZFATR011" , .T. , .F. )

        If !Empty(aRet)

            cDataIni := aRet[01]
            cDataFim := aRet[02]
            cStatus  := Substr(aRet[03],1,1)
        
        Else

            lReturn := .F.
            Break

        EndIf
    
    Else

        cDataIni := Date()
        cDataFim := Date()
        cStatus  := "5"
    
    EndIf

    // Busca informações dos Pagamentos Efetivados -> Tabela ZB1
    BeginSql Alias cAlias

        SELECT
            ZB1.ZB1_CNPJCL AS CNPJ,     // [01] | CNPJ
            ZB1.ZB1_NOMCLI AS NOME,     // [02] | NOME
            ZB1.ZB1_DOC    AS DOC,      // [03] | NOTA FISCAL
            ZB1.ZB1_SERIE  AS SERIE,    // [04] | SERIE
            ZB1.ZB1_LOTE   AS LOTE,     // [05] | LOTE
            ZB1.ZB1_VALOR  AS VALOR,    // [06] | VALOR
            ZB1.ZB1_DTLOTE AS DTLOTE,   // [07] | DATA DO LOTE
            ZB1.ZB1_NUMSEQ AS NUMSEQ,   // [08] | SEQUENCIAL
            ZB1.ZB1_CHVNFE AS CHAVE,    // [09] | CHAVE
            ZB1.ZB1_CHASSI AS CHASSI    // [10] | CHASSI
        FROM %Table:ZB1% ZB1
        WHERE ZB1.ZB1_FILIAL = %xFilial:ZB1%
            AND ZB1.ZB1_DTLOTE BETWEEN %Exp:cDataIni% AND %Exp:cDataFim%
            AND ZB1.ZB1_STATUS = %Exp:cStatus%
            AND ZB1.%notDel%

    EndSQL

    (cAlias)->(DbGoTop())

    If lJob .OR. lEmail

        If (cAlias)->(Eof())

            If lJob

                cErro := "Não houve pagamento efetivado na data: " + DToC(Date())
            
            Else

                FWAlertInfo("Não houve " + Substr(aRet[03],5,len(aRet[03])) + " no período selecionado: " + CRLF +;
                            "De " + DToC(cDataIni) + " Até " + DToC(cDataFim) )
                Break

            EndIf

        Else

            While !(cAlias)->(Eof())

                aLinha := {}

                AAdd( aLinha , { "CNPJ"     , (cAlias)->CNPJ                } ) // [01]
                AAdd( aLinha , { "NOME"     , (cAlias)->NOME                } ) // [02]
                AAdd( aLinha , { "DOC"      , (cAlias)->DOC                 } ) // [03]
                AAdd( aLinha , { "SERIE"    , (cAlias)->SERIE               } ) // [04]
                AAdd( aLinha , { "LOTE"     , (cAlias)->LOTE                } ) // [05]
                AAdd( aLinha , { "VALOR"    , cValToChar((cAlias)->VALOR)   } ) // [06]
                AAdd( aLinha , { "DTLOTE"   , (cAlias)->DTLOTE              } ) // [07]
                AAdd( aLinha , { "NUMSEQ"   , (cAlias)->NUMSEQ              } ) // [08]
                AAdd( aLinha , { "CHAVE"    , (cAlias)->CHAVE               } ) // [09]
                AAdd( aLinha , { "CHASSI"   , (cAlias)->CHASSI              } ) // [10]

                AAdd( aFidc , aLinha )

                (cAlias)->(dbSkip())

            EndDo
    
        EndIf

        NotificaEmail( aFidc , cErro ) // Envia email de notificação de falha na leitura do arquivo
    
    Else // Caso não seja job, gera o realtório no Excel

        cDiretorio := tFileDialog(;
            "Excel XLS (*.xls)|*.xls|" /*cTipArq*/,;  // Filtragem de tipos de arquivos que serão selecionados
            cTitle,;  // Título da Janela para seleção dos arquivos
            ,;         // Compatibilidade
            "\",;  // Diretório inicial da busca de arquivos
            .F.,;  // Se for .T., será uma Save Dialog, senão será Open Dialog
            GETF_RETDIRECTORY;          // Se não passar parâmetro, irá pegar apenas 1 arquivo; Se for informado GETF_MULTISELECT será possível pegar mais de 1 arquivo; Se for informado GETF_RETDIRECTORY será possível selecionar o diretório
            )

        cArquivo := cGetFile("Excel XLS (*.xls)|*.xls|",cTitle,,"\",.F.,,) + "ZFATR011.xls"

        //Criando o objeto que irá gerar o conteúdo do Excel
        oFWMsExcel := FWMSExcel():New()

        //Aba
        oFWMsExcel:AddworkSheet("Pagamentos Efetivados")

        //Criando a Tabela
        oFWMsExcel:AddTable("Pagamentos Efetivados","FIDC")
        oFWMsExcel:AddColumn( "Pagamentos Efetivados" , "FIDC" , "CNPJ"         ,1) // [01]
        oFWMsExcel:AddColumn( "Pagamentos Efetivados" , "FIDC" , "NOME"  	    ,1) // [02]
        oFWMsExcel:AddColumn( "Pagamentos Efetivados" , "FIDC" , "NOTA"         ,1) // [03]
        oFWMsExcel:AddColumn( "Pagamentos Efetivados" , "FIDC" , "SERIE" 	    ,1) // [04]
        oFWMsExcel:AddColumn( "Pagamentos Efetivados" , "FIDC" , "LOTE"  	    ,1) // [05]
        oFWMsExcel:AddColumn( "Pagamentos Efetivados" , "FIDC" , "VALOR" 	    ,1) // [06]
        oFWMsExcel:AddColumn( "Pagamentos Efetivados" , "FIDC" , "DATA DO LOTE" ,1) // [07]
        oFWMsExcel:AddColumn( "Pagamentos Efetivados" , "FIDC" , "SEQUENCIAL"   ,1) // [08]
        oFWMsExcel:AddColumn( "Pagamentos Efetivados" , "FIDC" , "CHAVE" 	    ,1) // [09]
        oFWMsExcel:AddColumn( "Pagamentos Efetivados" , "FIDC" , "CHASSI" 	    ,1) // [10]

        While !(cAlias)->(Eof())

            // Incrementa a mensagem na régua.
            IncProc("Exportando informações para Excel...")

            oFWMsExcel:AddRow("Pagamentos Efetivados","FIDC",{;
                (cAlias)->CNPJ              ,; // [01]
                (cAlias)->NOME              ,; // [02] 
                (cAlias)->DOC               ,; // [03] 
                (cAlias)->SERIE             ,; // [04] 
                (cAlias)->LOTE              ,; // [05] 
                (cAlias)->VALOR/*cValToChar((cAlias)->VALOR)*/ ,; // [06] 
                (cAlias)->DTLOTE            ,; // [07] 
                (cAlias)->NUMSEQ            ,; // [08] 
                (cAlias)->CHAVE             ,; // [09] 
                (cAlias)->CHASSI            ;  // [10] 
            })

            (cAlias)->(DbSkip())

        EndDo

        //Ativando o arquivo e gerando o xml
        oFWMsExcel:Activate()
        oFWMsExcel:GetXMLFile(cArquivo)

        //Abrindo o excel e abrindo o arquivo xml
        oExcel := MsExcel():New() 			    //Abre uma nova conexão com Excel
        oExcel:WorkBooks:Open(cArquivo) 	    //Abre uma planilha
        oExcel:SetVisible(.T.) 				    //Visualiza a planilha
        oExcel:Destroy()						//Encerra o processo do gerenciador de tarefas

    EndIf

End Sequence

Return lReturn

/*/{Protheus.doc} NotificaEmail
    (long_description)
    @type  Static Function
    @author Victor Gisoldi Matos
    @since 20/03/2026
    @version version
    @param param_name, param_type, param_descr
    @return return_var, return_type, return_description
    @example
    (examples)
    @see (links_or_references)
/*/
Static Function NotificaEmail(aFidc , cMsgErr)

Local aMailDest     := {"victor.gmatos@caoa.com.br"} //StrTokArr( AllTrim(SuperGetMV("CMV_FAT026",,"victor.gmatos@caoa.com.br")),  ";" )
Local cMailDestino  := aMailDest[1]
Local cMailCopia    := ""
Local cAssunto	    := "Pagamentos Efetivados - FIDC"
Local cHtml         := ""
Local aAttach       := ""
Local lMsgErro      := .F.
Local lMsgOK        := .F.
Local cObservacao   := ""
Local cReplyTo	    := ""
Local cRotina       := "ZFATR011"
Local n             := 0

Aeval(aMailDest, {|cIt| cMailCopia += cIT + ";"}, 2, Len(aMailDest))

cHtml := "<div style='font-family: Arial, sans-serif; font-size: 14px;'>"          
cHtml += "<p> Olá, " + cMailCopia + "</p>"
cHtml += "<p> Segue abaixo a lista dos Pagamentos Efetivados - FIDC </p>"
//cHtml += "<p> <strong>Nome do Arquivo:</strong> " + cArq + "</p>"
cHtml += "<p> <strong>Data da execução:</strong> " + DToC(Date()) + " " + time() + "</p>"
//cHtml += "<p> Por favor, informe ao setor de T.I.</p>"
cHtml += "<p> <strong>Detalhes:</strong></p>"
cHtml += "</div>"

If !Empty(aFidc)

    cHtml += "<table style='border-collapse: collapse; width: 100%;'>" // Estilo da tabela
    cHtml += "<thead>" // Cabeçalho da tabela
    cHtml += "  <tr>"
    cHtml += "      <th style='border: 1px solid black; padding: 6px; background-color: #d9d9d9;'>CNPJ</th>"
    cHtml += "      <th style='border: 1px solid black; padding: 6px; background-color: #d9d9d9;'>NOME</th>"
    cHtml += "      <th style='border: 1px solid black; padding: 6px; background-color: #d9d9d9;'>NOTA</th>"
    cHtml += "      <th style='border: 1px solid black; padding: 6px; background-color: #d9d9d9;'>SERIE</th>"
    cHtml += "      <th style='border: 1px solid black; padding: 6px; background-color: #d9d9d9;'>LOTE</th>"
    cHtml += "      <th style='border: 1px solid black; padding: 6px; background-color: #d9d9d9;'>VALOR</th>"
    cHtml += "      <th style='border: 1px solid black; padding: 6px; background-color: #d9d9d9;'>DATA DO LOTE</th>"
    cHtml += "      <th style='border: 1px solid black; padding: 6px; background-color: #d9d9d9;'>SEQUENCIAL</th>"
    cHtml += "      <th style='border: 1px solid black; padding: 6px; background-color: #d9d9d9;'>CHAVE</th>"
    cHtml += "      <th style='border: 1px solid black; padding: 6px; background-color: #d9d9d9;'>CHASSI</th>"
    cHtml += "  </tr>"
    cHtml += "</thead>"
    cHtml += "<tbody>" // Registros da tabela
    For n := 1 To Len(aFidc)

        cHtml += "  <tr>"
        cHtml += "      <td style='border: 1px solid black; padding: 6px;'> " + aFidc[n][01][02] + " </td>"
        cHtml += "      <td style='border: 1px solid black; padding: 6px;'> " + aFidc[n][02][02] + " </td>"
        cHtml += "      <td style='border: 1px solid black; padding: 6px;'> " + aFidc[n][03][02] + " </td>"
        cHtml += "      <td style='border: 1px solid black; padding: 6px;'> " + aFidc[n][04][02] + " </td>"
        cHtml += "      <td style='border: 1px solid black; padding: 6px;'> " + aFidc[n][05][02] + " </td>"
        cHtml += "      <td style='border: 1px solid black; padding: 6px;'> " + aFidc[n][06][02] + " </td>"
        cHtml += "      <td style='border: 1px solid black; padding: 6px;'> " + aFidc[n][07][02] + " </td>"
        cHtml += "      <td style='border: 1px solid black; padding: 6px;'> " + aFidc[n][08][02] + " </td>"
        cHtml += "      <td style='border: 1px solid black; padding: 6px;'> " + aFidc[n][09][02] + " </td>"
        cHtml += "      <td style='border: 1px solid black; padding: 6px;'> " + aFidc[n][10][02] + " </td>"
        cHtml += "  </tr>"

    Next n
    cHtml += "</tbody>"
    cHtml += "</table>"

Else

    cHtml += " " + cMsgErr + " " // Caso não tenha registros de Pagamentos Efetivados

EndIf

cHtml += "<h5>Este e-mail foi gerado pela rotina " + cRotina + " no ambiente " + GetEnvServer() + " </h5>"     

lRes := U_ZGENMAIL( cMailDestino , cMailCopia , cAssunto , cHtml , aAttach , lMsgErro , lMsgOK , cRotina , cObservacao , cReplyTo )

return
